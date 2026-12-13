//! Host-side packing for the GPU Stylization and PostProcess passes (`shaders/stylize*.slang`,
//! `shaders/postprocess.slang`). Mirrors `verion-stylization` with flat word buffers so both
//! Metal and Vulkan run the exact same shaders.

use std::collections::HashMap;

use verion_scene::{
    HatchProjection, HatchStyle, HighlightShape, ImageId, Material, Scene, StylizationLayer,
};

/// Words per material header in `stylizeHeaders`.
pub const HEADER_WORDS: usize = 28;
/// Words per stylization layer record in `stylizeLayers`.
pub const LAYER_WORDS: usize = 16;
/// Words of the stylize parameter block (`stylizeParams`).
pub const STYLIZE_PARAM_WORDS: usize = 40;

pub const LAYER_TOON_RAMP: u32 = 0;
pub const LAYER_SHADOW_PALETTE: u32 = 1;
pub const LAYER_RIM_LIGHT: u32 = 2;
pub const LAYER_MATCAP: u32 = 3;
pub const LAYER_STYLIZED_SPECULAR: u32 = 4;
pub const LAYER_FACE_SHADOW: u32 = 5;
pub const LAYER_HAIR_HIGHLIGHT: u32 = 6;
pub const LAYER_HATCH: u32 = 7;
pub const LAYER_PAINTERLY: u32 = 8;

pub const SHAPE_BAND: u32 = 0;
pub const SHAPE_ELLIPSE: u32 = 1;
pub const SHAPE_IMAGE: u32 = 2;

/// Whole-image color grade and post-process parameters passed to `shaders/postprocess.slang`
/// (mirrors `verion_stylization::ColorGrade` without introducing a crate dependency).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct PostGrade {
    pub exposure: f32,
    pub saturation: f32,
    pub white_balance: [f32; 3],
    pub bloom_intensity: f32,
    pub bloom_threshold: f32,
    pub bloom_radius: f32,
    pub chromatic_aberration: f32,
    pub contrast: f32,
    pub vignette_intensity: f32,
    pub vignette_smoothness: f32,
    pub grain_intensity: f32,
    pub sharpen: f32,
}

impl Default for PostGrade {
    fn default() -> Self {
        Self {
            exposure: 0.0,
            saturation: 1.0,
            white_balance: [1.0; 3],
            bloom_intensity: 0.0,
            bloom_threshold: 1.0,
            bloom_radius: 4.0,
            chromatic_aberration: 0.0,
            contrast: 1.0,
            vignette_intensity: 0.0,
            vignette_smoothness: 0.5,
            grain_intensity: 0.0,
            sharpen: 0.0,
        }
    }
}

impl PostGrade {
    /// True when any color-grade or screen-space post effect is non-identity.
    pub fn has_effects(&self) -> bool {
        self.exposure != 0.0
            || self.saturation != 1.0
            || self.white_balance != [1.0; 3]
            || self.bloom_intensity > 0.0
            || self.chromatic_aberration > 0.0
            || (self.contrast - 1.0).abs() > 1e-5
            || self.vignette_intensity > 0.0
            || self.grain_intensity > 0.0
            || self.sharpen > 0.0
    }
}

/// Flattened stylization tables for all materials and referenced images in a `Scene`.
#[derive(Debug, Default)]
pub struct PackedStylize {
    /// `HEADER_WORDS` per material.
    pub headers: Vec<u32>,
    /// `LAYER_WORDS` per layer across all materials.
    pub layers: Vec<u32>,
    /// Variable-length ramp thresholds and palette colors referenced by layers.
    pub data: Vec<f32>,
    /// 3 words per texture: `texels` rgb offset (in pixels), width, height.
    pub tex_info: Vec<u32>,
    /// Concatenated RGB texels (level 0 only, bilinear) for MatCap and Image highlights.
    pub texels: Vec<f32>,
    /// Whether any material has `HybridSurface::gi > 0`, which needs the ambient reduction pass.
    pub needs_ambient: bool,
    /// Whether any material has an active `OutlineStyle` with `HybridSurface::outline > 0`.
    pub needs_outline: bool,
    /// Whether any material needs `uvSdf` or `tangent` G-Buffer channels (`FaceShadow`,
    /// `HairHighlight`, or `OutlineStyle::width_mask`).
    pub needs_uv_sdf_tangent: bool,
    /// Number of materials in `headers`.
    pub material_count: u32,
}

fn push_ramp(ramp: &verion_scene::ToonRamp, data: &mut Vec<f32>) -> (u32, u32) {
    let offset = data.len() as u32;
    let count = ramp.thresholds.len() as u32;
    data.extend_from_slice(&ramp.thresholds);
    for c in &ramp.palette {
        data.extend_from_slice(c);
    }
    (count, offset)
}

fn outline_of(m: &Material) -> (f32, Option<&verion_scene::OutlineStyle>) {
    let opacity = m
        .stylization
        .iter()
        .find_map(|l| match l {
            StylizationLayer::HybridSurface(h) => Some(h.outline),
            _ => None,
        })
        .unwrap_or(0.0);
    let style = m.stylization.iter().find_map(|l| match l {
        StylizationLayer::OutlineStyle(o) => Some(o),
        _ => None,
    });
    (opacity, style)
}

/// Packs `scene.materials()` and the images referenced by `MatCap` / `HighlightShape::Image`.
pub fn pack_stylize(scene: &Scene) -> PackedStylize {
    let materials = scene.materials();
    let images = scene.images();
    let mut headers = Vec::with_capacity(materials.len() * HEADER_WORDS);
    let mut layers = Vec::new();
    let mut data = Vec::new();
    let mut tex_map: HashMap<usize, u32> = HashMap::new();
    let mut tex_info = Vec::new();
    let mut texels = Vec::new();
    let mut needs_ambient = false;
    let mut needs_outline = false;
    let mut needs_uv_sdf_tangent = false;

    let mut add_image = |id: ImageId| -> u32 {
        let idx = id.index();
        if let Some(&slot) = tex_map.get(&idx) {
            return slot;
        }
        let Some(img) = images.get(idx) else {
            return 0;
        };
        let slot = tex_map.len() as u32 + 1;
        tex_info.extend([(texels.len() / 3) as u32, img.width(), img.height()]);
        texels.extend(img.pixels().iter().flatten().copied());
        tex_map.insert(idx, slot);
        slot
    };

    for m in materials {
        let hybrid = m
            .stylization
            .iter()
            .find_map(|l| match l {
                StylizationLayer::HybridSurface(h) => Some(*h),
                _ => None,
            })
            .unwrap_or_default();
        if hybrid.gi > 0.0 {
            needs_ambient = true;
        }
        let layer_offset = (layers.len() / LAYER_WORDS) as u32;
        let mut layer_count = 0u32;
        // Per-material bitmask packed into `h[18]` so `stylize.slang` skips unneeded buffer reads:
        // bit 0: light slots, bit 1: view/normalView, bit 2: specular split,
        // bit 3: normals, bit 4: albedo, bit 5: any stylization active.
        let mut layer_flags = 0u32;
        if hybrid.gi > 0.0 {
            layer_flags |= (1 << 4) | (1 << 5);
        }
        if hybrid.reflection > 0.0 {
            layer_flags |= (1 << 0) | (1 << 2) | (1 << 3) | (1 << 5);
        }
        for layer in &m.stylization {
            let mut rec = [0u32; LAYER_WORDS];
            match layer {
                StylizationLayer::HybridSurface(_) | StylizationLayer::OutlineStyle(_) => continue,
                StylizationLayer::ToonRamp(r) => {
                    let (count, off) = push_ramp(r, &mut data);
                    rec[0] = LAYER_TOON_RAMP;
                    rec[1] = r.feather.to_bits();
                    rec[2] = r.light_wrap.to_bits();
                    rec[3] = count;
                    rec[4] = off;
                    layer_flags |= (1 << 0) | (1 << 5);
                }
                StylizationLayer::ShadowPalette(sp) => {
                    rec[0] = LAYER_SHADOW_PALETTE;
                    rec[1] = sp.direct.hue_shift.to_bits();
                    rec[2] = sp.direct.saturation.to_bits();
                    rec[3] = sp.direct.value.to_bits();
                    rec[4] = sp.indirect.hue_shift.to_bits();
                    rec[5] = sp.indirect.saturation.to_bits();
                    rec[6] = sp.indirect.value.to_bits();
                    layer_flags |= (1 << 0) | (1 << 5);
                }
                StylizationLayer::RimLight(rim) => {
                    rec[0] = LAYER_RIM_LIGHT;
                    rec[1] = rim.color[0].to_bits();
                    rec[2] = rim.color[1].to_bits();
                    rec[3] = rim.color[2].to_bits();
                    rec[4] = rim.width.to_bits();
                    rec[5] = rim.feather.to_bits();
                    rec[6] = rim.follow_light.to_bits();
                    rec[7] = rim.strength.to_bits();
                    layer_flags |= (1 << 0) | (1 << 1) | (1 << 3) | (1 << 5);
                }
                StylizationLayer::MatCap(mc) => {
                    rec[0] = LAYER_MATCAP;
                    rec[1] = add_image(mc.image);
                    rec[2] = mc.strength.to_bits();
                    rec[3] = mc.albedo.to_bits();
                    layer_flags |= (1 << 0) | (1 << 1) | (1 << 2) | (1 << 3) | (1 << 4) | (1 << 5);
                }
                StylizationLayer::StylizedSpecular(sp) => {
                    rec[0] = LAYER_STYLIZED_SPECULAR;
                    match sp.shape {
                        HighlightShape::Band => {
                            rec[1] = SHAPE_BAND;
                        }
                        HighlightShape::Ellipse { stretch, angle } => {
                            rec[1] = SHAPE_ELLIPSE;
                            rec[2] = stretch.to_bits();
                            rec[3] = angle.to_bits();
                        }
                        HighlightShape::Image { image, angle } => {
                            rec[1] = SHAPE_IMAGE;
                            rec[2] = add_image(image);
                            rec[3] = angle.to_bits();
                        }
                    }
                    rec[4] = sp.size.to_bits();
                    rec[5] = sp.feather.to_bits();
                    rec[6] = sp.color[0].to_bits();
                    rec[7] = sp.color[1].to_bits();
                    rec[8] = sp.color[2].to_bits();
                    rec[9] = sp.strength.to_bits();
                    if let Some(r) = &sp.ramp {
                        let (count, off) = push_ramp(r, &mut data);
                        rec[10] = 1;
                        rec[11] = r.feather.to_bits();
                        rec[12] = r.light_wrap.to_bits();
                        rec[13] = count;
                        rec[14] = off;
                    }
                    layer_flags |= (1 << 0) | (1 << 1) | (1 << 2) | (1 << 3) | (1 << 5);
                }
                StylizationLayer::FaceShadow(fs) => {
                    rec[0] = LAYER_FACE_SHADOW;
                    rec[1] = fs.sdf_texture.map_or(0, &mut add_image);
                    rec[2] = fs.forward[0].to_bits();
                    rec[3] = fs.forward[1].to_bits();
                    rec[4] = fs.forward[2].to_bits();
                    rec[5] = fs.right[0].to_bits();
                    rec[6] = fs.right[1].to_bits();
                    rec[7] = fs.right[2].to_bits();
                    rec[8] = fs.shadow_color[0].to_bits();
                    rec[9] = fs.shadow_color[1].to_bits();
                    rec[10] = fs.shadow_color[2].to_bits();
                    rec[11] = fs.feather.to_bits();
                    rec[12] = fs.offset.to_bits();
                    rec[13] = fs.strength.to_bits();
                    rec[14] = u32::from(fs.flip);
                    layer_flags |= (1 << 0) | (1 << 3) | (1 << 5);
                    needs_uv_sdf_tangent = true;
                }
                StylizationLayer::HairHighlight(hh) => {
                    rec[0] = LAYER_HAIR_HIGHLIGHT;
                    rec[1] = hh.shift_texture.map_or(0, &mut add_image);
                    rec[2] = hh.color[0].to_bits();
                    rec[3] = hh.color[1].to_bits();
                    rec[4] = hh.color[2].to_bits();
                    rec[5] = hh.strength.to_bits();
                    rec[6] = hh.size.to_bits();
                    rec[7] = hh.feather.to_bits();
                    rec[8] = hh.shift.to_bits();
                    rec[9] = hh.shift_scale.to_bits();
                    rec[10] = hh.angle.to_bits();
                    rec[11] = hh.secondary_color[0].to_bits();
                    rec[12] = hh.secondary_color[1].to_bits();
                    rec[13] = hh.secondary_color[2].to_bits();
                    rec[14] = hh.secondary_strength.to_bits();
                    rec[15] = hh.secondary_shift.to_bits();
                    layer_flags |= (1 << 0) | (1 << 1) | (1 << 2) | (1 << 3) | (1 << 5);
                    needs_uv_sdf_tangent = true;
                }
                StylizationLayer::Hatch(h) => {
                    rec[0] = LAYER_HATCH;
                    rec[1] = match h.style {
                        HatchStyle::CrossHatch => 0,
                        HatchStyle::Halftone => 1,
                        HatchStyle::ParallelLines => 2,
                    };
                    rec[2] = match h.projection {
                        HatchProjection::Screen => 0,
                        HatchProjection::Uv => 1,
                    };
                    rec[3] = h.ink_color[0].to_bits();
                    rec[4] = h.ink_color[1].to_bits();
                    rec[5] = h.ink_color[2].to_bits();
                    rec[6] = h.density.to_bits();
                    rec[7] = h.angle.to_bits();
                    rec[8] = h.thickness.to_bits();
                    rec[9] = h.thresholds[0].to_bits();
                    rec[10] = h.thresholds[1].to_bits();
                    rec[11] = h.thresholds[2].to_bits();
                    rec[12] = h.strength.to_bits();
                    rec[13] = h.paper_boost.to_bits();
                    layer_flags |= 1 << 5;
                    if h.projection == HatchProjection::Uv {
                        needs_uv_sdf_tangent = true;
                    }
                }
                StylizationLayer::Painterly(p) => {
                    rec[0] = LAYER_PAINTERLY;
                    rec[1] = p.brush_scale.to_bits();
                    rec[2] = p.brush_strength.to_bits();
                    rec[3] = p.watercolor_edge.to_bits();
                    rec[4] = p.paper_grain.to_bits();
                    rec[5] = p.pigment_bleed.to_bits();
                    rec[6] = p.opacity.to_bits();
                    layer_flags |= (1 << 0) | (1 << 5);
                }
            }
            layers.extend_from_slice(&rec);
            layer_count += 1;
        }

        let (op, style) = outline_of(m);
        let mut h = [0u32; HEADER_WORDS];
        h[0] = hybrid.diffuse.to_bits();
        h[1] = hybrid.specular.to_bits();
        h[2] = hybrid.gi.to_bits();
        h[3] = hybrid.shadow.to_bits();
        h[4] = hybrid.outline.to_bits();
        h[5] = hybrid.reflection.to_bits();
        h[6] = layer_offset;
        h[7] = layer_count;
        if op > 0.0
            && let Some(st) = style
        {
            needs_outline = true;
            if st.width_mask.is_some() {
                needs_uv_sdf_tangent = true;
            }
            h[8] = 1;
            h[9] = st.color[0].to_bits();
            h[10] = st.color[1].to_bits();
            h[11] = st.color[2].to_bits();
            h[12] = st.width.to_bits();
            h[13] = st.depth_threshold.to_bits();
            h[14] = st.crease_angle.to_radians().cos().to_bits();
            h[15] = st.smoothness.to_bits();
            h[16] = st.distance_fade.to_bits();
            h[17] = st.width_mask.map_or(0, &mut add_image);
            h[19] = st.silhouette_weight.to_bits();
            h[20] = st.crease_weight.to_bits();
            h[21] = st.material_boundary_weight.to_bits();
            h[22] = st.taper.to_bits();
            h[23] = st.wobble_amplitude.to_bits();
            h[24] = st.wobble_frequency.to_bits();
            h[25] = st.grain_strength.to_bits();
        }
        h[18] = layer_flags;
        headers.extend_from_slice(&h);
    }

    PackedStylize {
        headers,
        layers,
        data,
        tex_info,
        texels,
        needs_ambient,
        needs_outline,
        needs_uv_sdf_tangent,
        material_count: materials.len() as u32,
    }
}

/// Bitmask of the 4 LightingAOV light slots that can carry non-zero energy in `scene`.
pub fn active_slot_mask(scene: &Scene) -> u32 {
    let mut punctual = 0u32;
    let mut mask = 0u32;
    for light in scene.lights() {
        match light {
            verion_scene::Light::Point { .. }
            | verion_scene::Light::Directional { .. }
            | verion_scene::Light::Spot { .. } => {
                mask |= 1u32 << punctual.min(2);
                punctual += 1;
            }
            verion_scene::Light::EnvironmentMap { .. } => {
                mask |= 1u32 << 3;
            }
            verion_scene::Light::Environment { .. } => {}
        }
    }
    if scene
        .materials()
        .iter()
        .any(|m| m.base.emission_texture.is_some() || m.base.emission.iter().any(|&c| c > 0.0))
    {
        mask |= 1u32 << 3;
    }
    mask
}

/// Builds `stylizeParams` (`STYLIZE_PARAM_WORDS`) for `stylize_ambient`, `stylize` and `postprocess`.
pub fn stylize_params(
    scene: &Scene,
    width: u32,
    height: u32,
    samples: u32,
    adaptive: bool,
    grade: &PostGrade,
    ambient_groups: u32,
) -> [u32; STYLIZE_PARAM_WORDS] {
    let cam = scene.camera();
    let m = &cam.transform;
    let mut p = [0u32; STYLIZE_PARAM_WORDS];
    p[0] = width;
    p[1] = height;
    p[2] = samples.max(1);
    p[3] = adaptive as u32;
    p[4] = (cam.vertical_fov * 0.5).tan().to_bits();
    p[5] = cam.shift[0].to_bits();
    p[6] = cam.shift[1].to_bits();
    // Camera-to-world 3x3 rotation (columns 0, 1, 2): row-major 9 floats at 7..16
    for r in 0..3 {
        for c in 0..3 {
            p[7 + r * 3 + c] = m[r][c].to_bits();
        }
    }
    p[16] = grade.exposure.exp2().to_bits();
    p[17] = grade.saturation.to_bits();
    p[18] = grade.white_balance[0].to_bits();
    p[19] = grade.white_balance[1].to_bits();
    p[20] = grade.white_balance[2].to_bits();
    p[21] = scene.materials().len() as u32;
    p[22] = ambient_groups;
    p[23] = u32::from(
        grade.exposure != 0.0
            || grade.saturation != 1.0
            || grade.white_balance != [1.0; 3]
            || (grade.contrast - 1.0).abs() > 1e-5,
    );
    p[24] = grade.bloom_intensity.max(0.0).to_bits();
    p[25] = grade.bloom_threshold.max(0.0).to_bits();
    p[26] = grade.bloom_radius.clamp(0.5, 16.0).to_bits();
    p[27] = grade.chromatic_aberration.max(0.0).to_bits();
    p[28] = grade.contrast.clamp(0.1, 4.0).to_bits();
    p[29] = grade.vignette_intensity.clamp(0.0, 1.0).to_bits();
    p[30] = grade.vignette_smoothness.clamp(0.05, 1.0).to_bits();
    p[31] = grade.grain_intensity.clamp(0.0, 0.5).to_bits();
    p[32] = grade.sharpen.clamp(0.0, 1.0).to_bits();
    p[33] = 0.0f32.to_bits(); // dof_coc_scale (0 = off; set by Aerion when camera aperture > 0)
    p[34] = cam.focus_distance.max(1e-3).to_bits();
    let any_outline = scene.materials().iter().any(|m| {
        let (op, st) = outline_of(m);
        op > 0.0 && st.is_some()
    });
    p[35] = u32::from(any_outline); // bit 0: apply_outlines; bits 8..31: grain frame seed
    p[36] = 0.0f32.to_bits(); // motion_blur_scale (0 = off; set by Aerion when shutter > 0)
    p[37] = (active_slot_mask(scene) & 0xFu32) | 0x10u32; // bit 4 = valid mask, bits 0..3 = active light slots
    p
}

/// Computes the thin-lens Circle-of-Confusion pixel scale (`aperture * height / (2 * tan(fov/2))`)
/// for screen-space Bokeh DoF matching Verion's physical thin-lens camera model.
pub fn dof_coc_scale(scene: &Scene, height: u32) -> f32 {
    let cam = scene.camera();
    if cam.aperture_radius <= 0.0 {
        return 0.0;
    }
    let tan_half = (cam.vertical_fov * 0.5).tan().max(1e-5);
    cam.aperture_radius * (height as f32) / (2.0 * tan_half)
}

#[cfg(test)]
mod tests {
    use super::*;
    use verion_scene::{HybridSurface, Image, MatCap, OutlineStyle, ToonRamp};

    #[test]
    fn packs_headers_layers_ramps_and_images() {
        let mut s = Scene::new();
        let img = s.add_image(Image::new(2, 2, vec![[0.5; 3]; 4]).unwrap());
        s.add_material(Material {
            stylization: vec![
                StylizationLayer::HybridSurface(HybridSurface::TOON),
                StylizationLayer::ToonRamp(ToonRamp {
                    thresholds: vec![0.4],
                    feather: 0.1,
                    palette: vec![[0.2; 3], [1.0; 3]],
                    light_wrap: 0.05,
                }),
                StylizationLayer::MatCap(MatCap {
                    image: img,
                    strength: 0.5,
                    albedo: 1.0,
                }),
                StylizationLayer::OutlineStyle(OutlineStyle::default()),
            ],
            ..Default::default()
        });
        let p = pack_stylize(&s);
        assert!(p.needs_ambient);
        assert_eq!(p.material_count, 1);
        assert_eq!(p.headers.len(), HEADER_WORDS);
        assert_eq!(p.headers[7], 2); // ToonRamp + MatCap
        assert_eq!(p.headers[8], 1); // outline enabled
        assert_eq!(p.layers.len(), LAYER_WORDS * 2);
        assert_eq!(p.data.len(), 1 + 6); // 1 threshold + 2 rgb colors
        assert_eq!(p.tex_info, [0, 2, 2]);
        assert_eq!(p.texels.len(), 12);
    }
}
