//! Pure-Rust 3D LUT (`.cube`) and OpenColorIO (`.ocio`) view-transform pipeline.
//!
//! Parses standard Adobe/Iridas `.cube` 1D and 3D LUT files, evaluates 3D LUTs with exact
//! Sakamoto tetrahedral interpolation (matching OpenColorIO, Nuke, and DaVinci Resolve), and
//! resolves Display/View/Look LUT chains from `.ocio` configuration files with zero external
//! dependencies.

use std::{
    collections::BTreeMap,
    fs,
    path::{Path, PathBuf},
    sync::Arc,
};

/// A parsed 3D color lookup table (`.cube` format, R-fastest indexing).
#[derive(Clone, Debug, PartialEq)]
pub struct Lut3D {
    pub title: Option<String>,
    /// Grid dimension `N` (`2..=129`). Total entries = `N * N * N`.
    pub size: usize,
    /// Input domain minimum per channel (default `[0.0, 0.0, 0.0]`).
    pub domain_min: [f32; 3],
    /// Input domain maximum per channel (default `[1.0, 1.0, 1.0]`).
    pub domain_max: [f32; 3],
    /// RGB lattice values in `.cube` R-fastest order (`idx = r + size * (g + size * b)`).
    pub data: Vec<[f32; 3]>,
}

/// Runtime LUT grading configuration attached to render settings (non-physical; bypassed in
/// Reference mode).
#[derive(Clone, Debug, PartialEq)]
pub struct LutConfig {
    pub lut: Arc<Lut3D>,
    /// Blend strength in `0.0..=1.0` (`0.0` = bypass, `1.0` = full LUT).
    pub strength: f32,
    /// When true, applies an ACEScct-style log2 shaper before the LUT lookup so scene-linear HDR
    /// values (`0.0..16.0+`) map smoothly into the `[0, 1]` LUT domain.
    pub log_shaper: bool,
}

impl LutConfig {
    pub fn validate(&self) -> Result<(), String> {
        if !(self.strength.is_finite() && (0.0..=1.0).contains(&self.strength)) {
            return Err("lut strength must be finite and in 0..=1".into());
        }
        Ok(())
    }
}

impl Lut3D {
    /// Loads and parses a `.cube` LUT file from disk.
    pub fn from_file(path: &Path) -> Result<Self, String> {
        let text = fs::read_to_string(path)
            .map_err(|e| format!("failed to read LUT '{}': {e}", path.display()))?;
        Self::parse_cube(&text).map_err(|e| format!("invalid .cube LUT '{}': {e}", path.display()))
    }

    /// Parses an Adobe/Iridas `.cube` 3D (or 1D, promoted to separable 3D) LUT from text.
    pub fn parse_cube(text: &str) -> Result<Self, String> {
        let mut title: Option<String> = None;
        let mut size_3d: Option<usize> = None;
        let mut size_1d: Option<usize> = None;
        let mut domain_min = [0.0f32; 3];
        let mut domain_max = [1.0f32; 3];
        let mut entries: Vec<[f32; 3]> = Vec::new();

        for (line_idx, raw_line) in text.lines().enumerate() {
            let line = raw_line.split('#').next().unwrap_or("").trim();
            if line.is_empty() {
                continue;
            }
            let mut parts = line.split_whitespace();
            let Some(first) = parts.next() else {
                continue;
            };
            match first {
                "TITLE" => {
                    let rest = line["TITLE".len()..].trim();
                    let unquoted = rest.trim_matches('"');
                    if !unquoted.is_empty() {
                        title = Some(unquoted.to_string());
                    }
                }
                "LUT_3D_SIZE" => {
                    let n: usize = parts
                        .next()
                        .ok_or_else(|| format!("line {}: missing LUT_3D_SIZE value", line_idx + 1))?
                        .parse()
                        .map_err(|_| format!("line {}: invalid LUT_3D_SIZE", line_idx + 1))?;
                    if !(2..=129).contains(&n) {
                        return Err(format!("LUT_3D_SIZE {n} out of supported range 2..=129"));
                    }
                    size_3d = Some(n);
                    entries.reserve(n * n * n);
                }
                "LUT_1D_SIZE" => {
                    let n: usize = parts
                        .next()
                        .ok_or_else(|| format!("line {}: missing LUT_1D_SIZE value", line_idx + 1))?
                        .parse()
                        .map_err(|_| format!("line {}: invalid LUT_1D_SIZE", line_idx + 1))?;
                    if !(2..=65536).contains(&n) {
                        return Err(format!("LUT_1D_SIZE {n} out of range 2..=65536"));
                    }
                    size_1d = Some(n);
                }
                "DOMAIN_MIN" => {
                    domain_min = parse_vec3(parts, line_idx + 1, "DOMAIN_MIN")?;
                }
                "DOMAIN_MAX" => {
                    domain_max = parse_vec3(parts, line_idx + 1, "DOMAIN_MAX")?;
                }
                "LUT_1D_INPUT_RANGE" | "LUT_3D_INPUT_RANGE" => {
                    let lo: f32 = parts
                        .next()
                        .and_then(|s| s.parse().ok())
                        .ok_or_else(|| format!("line {}: invalid input range", line_idx + 1))?;
                    let hi: f32 = parts
                        .next()
                        .and_then(|s| s.parse().ok())
                        .ok_or_else(|| format!("line {}: invalid input range", line_idx + 1))?;
                    domain_min = [lo; 3];
                    domain_max = [hi; 3];
                }
                _ => {
                    let r: f32 = first.parse().map_err(|_| {
                        format!("line {}: unexpected token '{first}'", line_idx + 1)
                    })?;
                    let g: f32 = parts
                        .next()
                        .ok_or_else(|| format!("line {}: expected 3 floats", line_idx + 1))?
                        .parse()
                        .map_err(|_| format!("line {}: invalid float", line_idx + 1))?;
                    let b: f32 = parts
                        .next()
                        .ok_or_else(|| format!("line {}: expected 3 floats", line_idx + 1))?
                        .parse()
                        .map_err(|_| format!("line {}: invalid float", line_idx + 1))?;
                    if !(r.is_finite() && g.is_finite() && b.is_finite()) {
                        return Err(format!("line {}: non-finite LUT entry", line_idx + 1));
                    }
                    entries.push([r, g, b]);
                }
            }
        }

        for c in 0..3 {
            if !(domain_min[c].is_finite()
                && domain_max[c].is_finite()
                && domain_max[c] > domain_min[c])
            {
                return Err("DOMAIN_MAX must be strictly greater than DOMAIN_MIN".into());
            }
        }

        if let Some(n) = size_3d {
            let expected = n * n * n;
            if entries.len() != expected {
                return Err(format!(
                    "expected {expected} RGB entries for LUT_3D_SIZE {n}, found {}",
                    entries.len()
                ));
            }
            return Ok(Self {
                title,
                size: n,
                domain_min,
                domain_max,
                data: entries,
            });
        }

        if let Some(n1d) = size_1d {
            if entries.len() != n1d {
                return Err(format!(
                    "expected {n1d} RGB entries for LUT_1D_SIZE {n1d}, found {}",
                    entries.len()
                ));
            }
            // Promote 1D LUT to a separable 33^3 3D LUT by exact linear resampling of each channel.
            let n = 33usize;
            let sample_1d = |t: f32, ch: usize| -> f32 {
                let x = t.clamp(0.0, 1.0) * (n1d - 1) as f32;
                let i0 = (x.floor() as usize).min(n1d - 1);
                let i1 = (i0 + 1).min(n1d - 1);
                let f = x - i0 as f32;
                entries[i0][ch] * (1.0 - f) + entries[i1][ch] * f
            };
            let mut data = Vec::with_capacity(n * n * n);
            for bi in 0..n {
                let tb = bi as f32 / (n - 1) as f32;
                let vb = sample_1d(tb, 2);
                for gi in 0..n {
                    let tg = gi as f32 / (n - 1) as f32;
                    let vg = sample_1d(tg, 1);
                    for ri in 0..n {
                        let tr = ri as f32 / (n - 1) as f32;
                        let vr = sample_1d(tr, 0);
                        data.push([vr, vg, vb]);
                    }
                }
            }
            return Ok(Self {
                title,
                size: n,
                domain_min,
                domain_max,
                data,
            });
        }

        Err("missing LUT_3D_SIZE or LUT_1D_SIZE header".into())
    }

    #[inline]
    fn at(&self, r: usize, g: usize, b: usize) -> [f32; 3] {
        self.data[r + self.size * (g + self.size * b)]
    }

    /// Evaluates the 3D LUT using exact Sakamoto tetrahedral interpolation.
    pub fn sample_tetrahedral(&self, rgb: [f32; 3]) -> [f32; 3] {
        let max_idx = (self.size - 1) as f32;
        let norm = |v: f32, lo: f32, hi: f32| -> f32 { ((v - lo) / (hi - lo)).clamp(0.0, 1.0) };
        let rx = norm(rgb[0], self.domain_min[0], self.domain_max[0]) * max_idx;
        let gx = norm(rgb[1], self.domain_min[1], self.domain_max[1]) * max_idx;
        let bx = norm(rgb[2], self.domain_min[2], self.domain_max[2]) * max_idx;

        let r0 = (rx.floor() as usize).min(self.size - 1);
        let g0 = (gx.floor() as usize).min(self.size - 1);
        let b0 = (bx.floor() as usize).min(self.size - 1);
        let r1 = (r0 + 1).min(self.size - 1);
        let g1 = (g0 + 1).min(self.size - 1);
        let b1 = (b0 + 1).min(self.size - 1);

        let fr = rx - r0 as f32;
        let fg = gx - g0 as f32;
        let fb = bx - b0 as f32;

        let c000 = self.at(r0, g0, b0);
        let c111 = self.at(r1, g1, b1);

        let (c1, c2, w1, w2, w3) = if fr >= fg {
            if fg >= fb {
                // fr >= fg >= fb
                (
                    self.at(r1, g0, b0),
                    self.at(r1, g1, b0),
                    fr - fg,
                    fg - fb,
                    fb,
                )
            } else if fr >= fb {
                // fr >= fb > fg
                (
                    self.at(r1, g0, b0),
                    self.at(r1, g0, b1),
                    fr - fb,
                    fb - fg,
                    fg,
                )
            } else {
                // fb > fr >= fg
                (
                    self.at(r0, g0, b1),
                    self.at(r1, g0, b1),
                    fb - fr,
                    fr - fg,
                    fg,
                )
            }
        } else if fb > fg {
            // fb > fg > fr
            (
                self.at(r0, g0, b1),
                self.at(r0, g1, b1),
                fb - fg,
                fg - fr,
                fr,
            )
        } else if fb > fr {
            // fg >= fb > fr
            (
                self.at(r0, g1, b0),
                self.at(r0, g1, b1),
                fg - fb,
                fb - fr,
                fr,
            )
        } else {
            // fg > fr >= fb
            (
                self.at(r0, g1, b0),
                self.at(r1, g1, b0),
                fg - fr,
                fr - fb,
                fb,
            )
        };
        let w0 = 1.0 - w1 - w2 - w3;

        [
            c000[0] * w0 + c1[0] * w1 + c2[0] * w2 + c111[0] * w3,
            c000[1] * w0 + c1[1] * w1 + c2[1] * w2 + c111[1] * w3,
            c000[2] * w0 + c1[2] * w1 + c2[2] * w2 + c111[2] * w3,
        ]
    }

    /// Applies this LUT in-place to an RGB pixel buffer, blended by `strength` (`0..=1`).
    /// When `log_shaper` is true, encodes linear HDR input through ACEScct before lookup.
    pub fn apply_image(&self, pixels: &mut [[f32; 3]], strength: f32, log_shaper: bool) {
        let s = strength.clamp(0.0, 1.0);
        if s <= 0.0 {
            return;
        }
        let inv = 1.0 - s;
        for p in pixels {
            let inp = if log_shaper {
                [
                    acescct_encode(p[0]),
                    acescct_encode(p[1]),
                    acescct_encode(p[2]),
                ]
            } else {
                *p
            };
            let out = self.sample_tetrahedral(inp);
            p[0] = p[0] * inv + out[0] * s;
            p[1] = p[1] * inv + out[1] * s;
            p[2] = p[2] * inv + out[2] * s;
        }
    }
}

/// ACEScct transfer function (S-2016-001) mapping scene-linear HDR into `[0, 1]` log space.
#[inline]
fn acescct_encode(lin: f32) -> f32 {
    if lin <= 0.007_812_5 {
        10.540_238 * lin + 0.072_905_53
    } else {
        (lin.log2() + 9.72) / 17.52
    }
}

fn parse_vec3<'a>(
    mut parts: impl Iterator<Item = &'a str>,
    line: usize,
    keyword: &str,
) -> Result<[f32; 3], String> {
    let mut out = [0.0f32; 3];
    for v in &mut out {
        *v = parts
            .next()
            .ok_or_else(|| format!("line {line}: {keyword} expects 3 floats"))?
            .parse()
            .map_err(|_| format!("line {line}: invalid float in {keyword}"))?;
    }
    Ok(out)
}

/// Minimal pure-Rust OpenColorIO (`.ocio`) configuration reader for discovering Display/View and
/// Look `.cube` LUT chains.
#[derive(Clone, Debug)]
pub struct OcioConfig {
    root_dir: PathBuf,
    search_paths: Vec<PathBuf>,
    /// `display -> (view -> colorspace_name)`
    displays: BTreeMap<String, BTreeMap<String, String>>,
    /// `look_name -> first referenced .cube file`
    looks: BTreeMap<String, Option<String>>,
    /// `colorspace_name -> first referenced .cube file`
    colorspaces: BTreeMap<String, Option<String>>,
}

impl OcioConfig {
    /// Reads and parses a `.ocio` config file from disk.
    pub fn from_file(path: &Path) -> Result<Self, String> {
        let text = fs::read_to_string(path)
            .map_err(|e| format!("failed to read OCIO config '{}': {e}", path.display()))?;
        let root_dir = path
            .parent()
            .unwrap_or_else(|| Path::new("."))
            .to_path_buf();
        Self::parse(&text, root_dir)
    }

    /// Parses an OCIO v1/v2 YAML config string relative to `root_dir`.
    pub fn parse(text: &str, root_dir: PathBuf) -> Result<Self, String> {
        let mut search_paths: Vec<PathBuf> = vec![PathBuf::from("luts")];
        let mut displays: BTreeMap<String, BTreeMap<String, String>> = BTreeMap::new();
        let mut looks: BTreeMap<String, Option<String>> = BTreeMap::new();
        let mut colorspaces: BTreeMap<String, Option<String>> = BTreeMap::new();

        #[derive(Clone, Copy, PartialEq, Eq)]
        enum Section {
            None,
            Displays,
            Looks,
            Colorspaces,
        }
        let mut section = Section::None;
        let mut cur_display: Option<String> = None;
        let mut cur_entry: Option<String> = None;

        for raw in text.lines() {
            let without_comment = raw.split('#').next().unwrap_or("");
            if without_comment.trim().is_empty() {
                continue;
            }
            let indent = without_comment.len() - without_comment.trim_start().len();
            let trimmed = without_comment.trim();

            if indent == 0 {
                cur_display = None;
                cur_entry = None;
                if let Some(rest) = trimmed.strip_prefix("search_path:") {
                    let val = rest.trim().trim_matches('"').trim_matches('\'');
                    if !val.is_empty() {
                        search_paths = val
                            .split([':', ';'])
                            .map(|p| PathBuf::from(p.trim()))
                            .filter(|p| !p.as_os_str().is_empty())
                            .collect();
                    }
                    section = Section::None;
                } else if trimmed.starts_with("displays:") {
                    section = Section::Displays;
                } else if trimmed.starts_with("looks:") {
                    section = Section::Looks;
                } else if trimmed.starts_with("colorspaces:")
                    || trimmed.starts_with("view_transforms:")
                {
                    section = Section::Colorspaces;
                } else {
                    section = Section::None;
                }
                continue;
            }

            match section {
                Section::Displays => {
                    if !trimmed.starts_with('-') && trimmed.ends_with(':') {
                        let name = trimmed.trim_end_matches(':').trim().trim_matches('"');
                        cur_display = Some(name.to_string());
                        displays.entry(name.to_string()).or_default();
                    } else if let Some(disp) = cur_display.as_ref()
                        && trimmed.contains("<View>")
                        && let Some(inner) = extract_braces(trimmed)
                    {
                        let kv = parse_inline_map(inner);
                        if let Some(view_name) = kv.get("name") {
                            let target = kv
                                .get("colorspace")
                                .or_else(|| kv.get("view_transform"))
                                .cloned()
                                .unwrap_or_default();
                            displays
                                .entry(disp.clone())
                                .or_default()
                                .insert(view_name.clone(), target);
                        }
                    }
                }
                Section::Looks => {
                    if let Some(name) = parse_yaml_name(trimmed) {
                        cur_entry = Some(name.clone());
                        looks.entry(name).or_insert(None);
                    } else if let Some(name) = cur_entry.as_ref()
                        && let Some(src) = extract_file_transform_src(trimmed)
                    {
                        looks.insert(name.clone(), Some(src));
                    }
                }
                Section::Colorspaces => {
                    if let Some(name) = parse_yaml_name(trimmed) {
                        cur_entry = Some(name.clone());
                        colorspaces.entry(name).or_insert(None);
                    } else if let Some(name) = cur_entry.as_ref()
                        && let Some(src) = extract_file_transform_src(trimmed)
                    {
                        colorspaces.insert(name.clone(), Some(src));
                    }
                }
                Section::None => {}
            }
        }

        Ok(Self {
            root_dir,
            search_paths,
            displays,
            looks,
            colorspaces,
        })
    }

    /// Lists all `(display, view)` pairs declared in this OCIO config.
    pub fn list_views(&self) -> Vec<(String, String)> {
        let mut out = Vec::new();
        for (disp, views) in &self.displays {
            for view in views.keys() {
                out.push((disp.clone(), view.clone()));
            }
        }
        out
    }

    /// Lists all Look names declared in this OCIO config.
    pub fn list_looks(&self) -> Vec<String> {
        self.looks.keys().cloned().collect()
    }

    fn find_lut_file(&self, src: &str) -> Option<PathBuf> {
        let direct = self.root_dir.join(src);
        if direct.is_file() {
            return Some(direct);
        }
        for sp in &self.search_paths {
            let cand = self.root_dir.join(sp).join(src);
            if cand.is_file() {
                return Some(cand);
            }
        }
        None
    }

    /// Resolves and parses the `.cube` LUT associated with `(display, view)`, if any.
    pub fn resolve_view_lut(&self, display: &str, view: &str) -> Result<Option<Lut3D>, String> {
        let Some(views) = self.displays.get(display) else {
            return Err(format!("OCIO display '{display}' not found"));
        };
        let Some(cs_name) = views.get(view) else {
            return Err(format!(
                "OCIO view '{view}' not found in display '{display}'"
            ));
        };
        let Some(Some(src)) = self.colorspaces.get(cs_name) else {
            return Ok(None);
        };
        let path = self
            .find_lut_file(src)
            .ok_or_else(|| format!("OCIO LUT file '{src}' not found in search paths"))?;
        Lut3D::from_file(&path).map(Some)
    }

    /// Resolves and parses the `.cube` LUT associated with a named OCIO Look, if any.
    pub fn resolve_look_lut(&self, look: &str) -> Result<Option<Lut3D>, String> {
        let Some(src_opt) = self.looks.get(look) else {
            return Err(format!("OCIO look '{look}' not found"));
        };
        let Some(src) = src_opt else {
            return Ok(None);
        };
        let path = self
            .find_lut_file(src)
            .ok_or_else(|| format!("OCIO look LUT '{src}' not found in search paths"))?;
        Lut3D::from_file(&path).map(Some)
    }
}

fn extract_braces(s: &str) -> Option<&str> {
    let start = s.find('{')?;
    let end = s.rfind('}')?;
    (end > start).then(|| &s[start + 1..end])
}

fn parse_inline_map(inner: &str) -> BTreeMap<String, String> {
    let mut map = BTreeMap::new();
    for pair in inner.split(',') {
        if let Some((k, v)) = pair.split_once(':') {
            let key = k.trim().to_string();
            let val = v.trim().trim_matches('"').trim_matches('\'').to_string();
            if !key.is_empty() {
                map.insert(key, val);
            }
        }
    }
    map
}

fn parse_yaml_name(trimmed: &str) -> Option<String> {
    let rest = trimmed
        .strip_prefix("name:")
        .or_else(|| trimmed.strip_prefix("- name:"))?;
    let val = rest.trim().trim_matches('"').trim_matches('\'');
    (!val.is_empty()).then(|| val.to_string())
}

fn extract_file_transform_src(trimmed: &str) -> Option<String> {
    if !trimmed.contains("<FileTransform>") {
        return None;
    }
    let inner = extract_braces(trimmed)?;
    let kv = parse_inline_map(inner);
    let src = kv.get("src")?;
    if src.to_ascii_lowercase().ends_with(".cube") {
        Some(src.clone())
    } else {
        None
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn identity_cube_2() -> &'static str {
        r#"
# Minimal 2x2x2 identity 3D LUT
TITLE "Identity 2"
DOMAIN_MIN 0.0 0.0 0.0
DOMAIN_MAX 1.0 1.0 1.0
LUT_3D_SIZE 2
0.0 0.0 0.0
1.0 0.0 0.0
0.0 1.0 0.0
1.0 1.0 0.0
0.0 0.0 1.0
1.0 0.0 1.0
0.0 1.0 1.0
1.0 1.0 1.0
"#
    }

    #[test]
    fn identity_lut_preserves_colors_with_tetrahedral_interpolation() {
        let lut = Lut3D::parse_cube(identity_cube_2()).expect("parse identity cube");
        assert_eq!(lut.title.as_deref(), Some("Identity 2"));
        assert_eq!(lut.size, 2);
        for rgb in [
            [0.0, 0.0, 0.0],
            [1.0, 1.0, 1.0],
            [0.25, 0.5, 0.75],
            [0.8, 0.3, 0.1],
            [0.4, 0.9, 0.2],
            [0.15, 0.2, 0.95],
            [0.6, 0.6, 0.6],
        ] {
            let out = lut.sample_tetrahedral(rgb);
            for c in 0..3 {
                assert!(
                    (out[c] - rgb[c]).abs() < 1e-6,
                    "mismatch for {rgb:?}: got {out:?}"
                );
            }
        }
    }

    #[test]
    fn custom_domain_and_strength_blend() {
        let cube = r#"
LUT_3D_SIZE 2
DOMAIN_MIN 0.0 0.0 0.0
DOMAIN_MAX 2.0 2.0 2.0
0.0 0.0 0.0
0.0 0.0 1.0
0.0 1.0 0.0
0.0 1.0 1.0
1.0 0.0 0.0
1.0 0.0 1.0
1.0 1.0 0.0
1.0 1.0 1.0
"#;
        // Swaps R and B across [0, 2].
        let lut = Lut3D::parse_cube(cube).expect("parse swap cube");
        let mut px = vec![[2.0, 1.0, 0.0]];
        lut.apply_image(&mut px, 0.5, false);
        // Full LUT output for [2, 1, 0] is [0.0, 0.5, 1.0]; 50% blend with [2.0, 1.0, 0.0] -> [1.0, 0.75, 0.5].
        assert!((px[0][0] - 1.0).abs() < 1e-5);
        assert!((px[0][1] - 0.75).abs() < 1e-5);
        assert!((px[0][2] - 0.5).abs() < 1e-5);
    }

    #[test]
    fn ocio_config_resolves_view_and_look_cube_luts() {
        let dir = std::env::temp_dir().join(format!("verion-ocio-test-{}", std::process::id()));
        let luts_dir = dir.join("luts");
        fs::create_dir_all(&luts_dir).unwrap();
        fs::write(luts_dir.join("filmic.cube"), identity_cube_2()).unwrap();
        let ocio = r#"
ocio_profile_version: 2
search_path: luts

displays:
  sRGB:
    - !<View> {name: Filmic, colorspace: Filmic sRGB}

looks:
  - !<Look>
    name: WarmLook
    process_space: Linear
    transform: !<FileTransform> {src: filmic.cube}

colorspaces:
  - !<ColorSpace>
    name: Filmic sRGB
    from_reference: !<FileTransform> {src: filmic.cube}
"#;
        let cfg = OcioConfig::parse(ocio, dir.clone()).expect("parse ocio");
        assert_eq!(cfg.list_views(), vec![("sRGB".into(), "Filmic".into())]);
        assert_eq!(cfg.list_looks(), vec!["WarmLook".to_string()]);
        let v_lut = cfg
            .resolve_view_lut("sRGB", "Filmic")
            .unwrap()
            .expect("view lut");
        assert_eq!(v_lut.size, 2);
        let l_lut = cfg.resolve_look_lut("WarmLook").unwrap().expect("look lut");
        assert_eq!(l_lut.size, 2);
        let _ = fs::remove_dir_all(&dir);
    }
}
