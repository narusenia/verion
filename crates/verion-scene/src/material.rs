use crate::ImageId;

/// Material IR, split per ADR-0008 so stylization never leaks into the physical base.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Material {
    pub base: BaseBsdf,
    /// Applied on top of `base` for stylized output only; Reference mode ignores it.
    pub stylization: Vec<StylizationLayer>,
    pub outputs: OutputChannels,
}

/// Physically based surface response (glTF metallic-roughness model, REQ-CORE-003).
#[derive(Clone, Debug, PartialEq)]
pub struct BaseBsdf {
    pub base_color: [f32; 3],
    pub metallic: f32,
    pub roughness: f32,
    /// 0 = opaque, 1 = fully transmissive dielectric.
    pub transmission: f32,
    pub ior: f32,
    /// Strength of the clear coat, a dielectric (IOR 1.5) GGX layer over the base, in `0..=1`
    /// (`KHR_materials_clearcoat`). 0 = none.
    pub clearcoat: f32,
    /// Roughness of the coat, in `0..=1`.
    pub clearcoat_roughness: f32,
    /// Color of the sheen layer, a Charlie-distribution lobe for fabric that sits under the coat
    /// and over the base (`KHR_materials_sheen`). Black = none. Linear, in the scene's working space.
    pub sheen_color: [f32; 3],
    /// Roughness of the sheen, in `0..=1`.
    pub sheen_roughness: f32,
    /// Strength of dispersion, `20 / Abbe number`, `>= 0` (`KHR_materials_dispersion`). 0 = none.
    /// Spreads the IOR of the transmission per color channel: red `ior - h`, green `ior`, blue
    /// `ior + h` with `h = (ior - 1) * 0.025 * dispersion`.
    pub dispersion: f32,
    /// Chance that a ray is stopped by the surface, in `0..=1`; otherwise it passes straight through
    /// (alpha). 1 = opaque. Stochastic, so it converges with the samples. Shadow rays follow the same
    /// rule, so a translucent surface casts a partial shadow.
    pub opacity: f32,
    /// Multiplies `opacity` with the image's red channel (alpha stored as a gray image; glTF `BLEND` and `MASK`
    /// take it from the base color texture's alpha). Leaves, fences and hair cards need it.
    pub opacity_texture: Option<ImageId>,
    pub emission: [f32; 3],
    /// Textures multiply the factors above (glTF semantics) and hold linear values. Sampling is
    /// repeat-wrapped trilinear; UVs come from the mesh. The image ids must come from the same scene.
    pub base_color_texture: Option<ImageId>,
    /// Roughness in green, metallic in blue.
    pub metallic_roughness_texture: Option<ImageId>,
    pub emission_texture: Option<ImageId>,
    /// Tangent-space normal map (+Y up, glTF convention). Tangents are derived from the UVs.
    pub normal_texture: Option<ImageId>,
    /// Scales the map's x and y before normalizing.
    pub normal_scale: f32,
    /// Subsurface scattering blend weight in `0..=1` (0 = none, 1 = full subsurface diffusion).
    pub subsurface: f32,
    /// Mean free path / scattering radius per RGB channel in scene meters (e.g. snow `[0.08; 3]`,
    /// skin `[0.03, 0.008, 0.004]`).
    pub subsurface_radius: [f32; 3],
    /// Interior medium absorption/body color in linear RGB for translucent surfaces (e.g. water).
    pub volume_absorption: [f32; 3],
    /// Optical density of the interior medium (`>= 0`; 0 = none). Drives Beer-Lambert depth
    /// attenuation `exp(-sigma_a * depth)` and in-scattered body color behind translucent surfaces.
    pub volume_density: f32,
}

impl Default for BaseBsdf {
    fn default() -> Self {
        Self {
            base_color: [0.8; 3],
            metallic: 0.0,
            roughness: 0.5,
            transmission: 0.0,
            ior: 1.5,
            clearcoat: 0.0,
            clearcoat_roughness: 0.0,
            sheen_color: [0.0; 3],
            sheen_roughness: 0.0,
            dispersion: 0.0,
            opacity: 1.0,
            opacity_texture: None,
            emission: [0.0; 3],
            base_color_texture: None,
            metallic_roughness_texture: None,
            emission_texture: None,
            normal_texture: None,
            normal_scale: 1.0,
            subsurface: 0.0,
            subsurface_radius: [0.05; 3],
            volume_absorption: [0.0; 3],
            volume_density: 0.0,
        }
    }
}

/// Stylization is non-physical: Reference mode must skip every layer (ADR-0008).
#[derive(Clone, Debug, PartialEq)]
pub enum StylizationLayer {
    HybridSurface(HybridSurface),
    ToonRamp(ToonRamp),
    ShadowPalette(ShadowPalette),
    RimLight(RimLight),
    StylizedSpecular(StylizedSpecular),
    OutlineStyle(OutlineStyle),
    MatCap(MatCap),
    FaceShadow(FaceShadow),
    HairHighlight(HairHighlight),
    Hatch(HatchLayer),
    Painterly(PainterlyLayer),
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub enum StylizationError {
    /// A parameter is outside its range (NaN counts as outside).
    OutOfRange(&'static str),
    /// `ToonRamp` needs one palette color per band.
    PaletteLength { expected: usize, found: usize },
}

impl StylizationLayer {
    pub fn validate(&self) -> Result<(), StylizationError> {
        match self {
            Self::HybridSurface(h) => h.validate(),
            Self::ToonRamp(t) => t.validate(),
            Self::ShadowPalette(s) => s.validate(),
            Self::RimLight(r) => r.validate(),
            Self::StylizedSpecular(s) => s.validate(),
            Self::OutlineStyle(o) => o.validate(),
            Self::MatCap(m) => m.validate(),
            Self::FaceShadow(f) => f.validate(),
            Self::HairHighlight(h) => h.validate(),
            Self::Hatch(h) => h.validate(),
            Self::Painterly(p) => p.validate(),
        }
    }
}

/// Shading looked up from an image by the view-space normal (REQ-STY-012): the diffuse and the
/// specular are replaced by the image color, `strength` blending it with the physical result.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct MatCap {
    /// A square picture of a lit sphere seen head-on, in the working space.
    pub image: ImageId,
    /// 0 keeps the physical shading, 1 replaces it.
    pub strength: f32,
    /// How much the image color is multiplied by the base color (0 uses the image as is).
    pub albedo: f32,
}

impl MatCap {
    fn validate(&self) -> Result<(), StylizationError> {
        unit_range("matcap.strength", self.strength)?;
        unit_range("matcap.albedo", self.albedo)
    }
}

/// Per-component blend between the physical result and the toon result (REQ-STY-001).
/// 0 = physical, 1 = fully stylized; each is in `0..=1`.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct HybridSurface {
    pub diffuse: f32,
    pub specular: f32,
    pub gi: f32,
    pub shadow: f32,
    pub outline: f32,
    /// How much of the indirect specular (reflections) is removed; 0 keeps it as rendered. The
    /// direct highlight is `specular`'s business.
    pub reflection: f32,
}

impl HybridSurface {
    /// Every component fully stylized.
    pub const TOON: Self = Self {
        diffuse: 1.0,
        specular: 1.0,
        gi: 1.0,
        shadow: 1.0,
        outline: 1.0,
        // Reflections stay: nothing stylizes them yet, and removing them flattens glossy surfaces.
        reflection: 0.0,
    };

    fn validate(&self) -> Result<(), StylizationError> {
        for (name, v) in [
            ("hybrid.diffuse", self.diffuse),
            ("hybrid.specular", self.specular),
            ("hybrid.gi", self.gi),
            ("hybrid.shadow", self.shadow),
            ("hybrid.outline", self.outline),
            ("hybrid.reflection", self.reflection),
        ] {
            unit_range(name, v)?;
        }
        Ok(())
    }
}

/// Quantizes each light's contribution into shadow bands (REQ-STY-002).
/// Band count is `thresholds.len() + 1`, bands ordered dark to lit.
#[derive(Clone, Debug, PartialEq)]
pub struct ToonRamp {
    /// Strictly increasing values in `0..=1` on the light's N·L-style response.
    pub thresholds: Vec<f32>,
    /// Soft edge width at each threshold, in `0..=1`; 0 is a hard step.
    pub feather: f32,
    /// One linear RGB multiplier per band, dark to lit.
    pub palette: Vec<[f32; 3]>,
    /// How far light wraps past the terminator, in `0..=1`.
    pub light_wrap: f32,
}

impl ToonRamp {
    fn validate(&self) -> Result<(), StylizationError> {
        for &t in &self.thresholds {
            unit_range("toon.thresholds", t)?;
        }
        if !self.thresholds.windows(2).all(|w| w[0] < w[1]) {
            return Err(StylizationError::OutOfRange("toon.thresholds"));
        }
        unit_range("toon.feather", self.feather)?;
        unit_range("toon.light_wrap", self.light_wrap)?;
        let expected = self.thresholds.len() + 1;
        if self.palette.len() != expected {
            return Err(StylizationError::PaletteLength {
                expected,
                found: self.palette.len(),
            });
        }
        if !self
            .palette
            .iter()
            .flatten()
            .all(|c| c.is_finite() && *c >= 0.0)
        {
            return Err(StylizationError::OutOfRange("toon.palette"));
        }
        Ok(())
    }
}

/// Color grade applied to the shadowed part of a component (REQ-STY-003). The default changes nothing.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct ColorAdjust {
    /// Degrees, in `-180..=180`.
    pub hue_shift: f32,
    /// Multiplier on saturation, `>= 0`; 1 keeps it.
    pub saturation: f32,
    /// Multiplier on value (brightness), `>= 0`; 1 keeps it.
    pub value: f32,
}

impl Default for ColorAdjust {
    fn default() -> Self {
        Self {
            hue_shift: 0.0,
            saturation: 1.0,
            value: 1.0,
        }
    }
}

/// Separate grades for the direct shadow (the direct diffuse where light is missing) and the
/// indirect shadow (the bounce light that fills it). Strength comes from `HybridSurface::shadow`.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct ShadowPalette {
    pub direct: ColorAdjust,
    pub indirect: ColorAdjust,
}

impl ShadowPalette {
    fn validate(&self) -> Result<(), StylizationError> {
        for (name, a) in [
            ("shadow.direct", self.direct),
            ("shadow.indirect", self.indirect),
        ] {
            let ok = (-180.0..=180.0).contains(&a.hue_shift)
                && a.saturation.is_finite()
                && a.saturation >= 0.0
                && a.value.is_finite()
                && a.value >= 0.0;
            if !ok {
                return Err(StylizationError::OutOfRange(name));
            }
        }
        Ok(())
    }
}

/// A non-physical rim added to the final color near the silhouette (REQ-STY-005). Its color and
/// strength do not depend on the light's strength.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct RimLight {
    /// Linear RGB in the working space, each `>= 0`.
    pub color: [f32; 3],
    /// Width of the rim band, in `0..=1`: the band starts where `1 - N·V` passes `1 - width`.
    pub width: f32,
    /// Soft edge width of the band, in `0..=1`.
    pub feather: f32,
    /// 0 = the rim runs all around, 1 = only on the side facing the light.
    pub follow_light: f32,
    /// Multiplier on the added rim, `>= 0`; 0 turns it off.
    pub strength: f32,
}

impl Default for RimLight {
    fn default() -> Self {
        Self {
            color: [1.0; 3],
            width: 0.3,
            feather: 0.05,
            follow_light: 1.0,
            strength: 1.0,
        }
    }
}

impl RimLight {
    fn validate(&self) -> Result<(), StylizationError> {
        if !self.color.iter().all(|c| c.is_finite() && *c >= 0.0) {
            return Err(StylizationError::OutOfRange("rim.color"));
        }
        if !(self.strength.is_finite() && self.strength >= 0.0) {
            return Err(StylizationError::OutOfRange("rim.strength"));
        }
        unit_range("rim.width", self.width)?;
        unit_range("rim.feather", self.feather)?;
        unit_range("rim.follow_light", self.follow_light)
    }
}

/// Outline of a `StylizedSpecular` highlight. Ellipse and image shapes are measured in a frame
/// that lies in the surface and lines up with the screen (x toward the camera's right).
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub enum HighlightShape {
    /// A round band: `1 - N·H <= size`.
    #[default]
    Band,
    /// A band stretched `stretch` times along the axis `angle` degrees counter-clockwise from the
    /// screen's right (`stretch` in `0.1..=10`, `angle` in `-180..=180`).
    Ellipse { stretch: f32, angle: f32 },
    /// A hand-drawn shape: the image's color is the highlight (black outside), centred on the
    /// highlight, its width spanning the round band of `size`, rotated by `angle` degrees.
    Image { image: ImageId, angle: f32 },
}

/// Per-light banded highlight that replaces the physical specular, blended by
/// `HybridSurface::specular` (REQ-STY-004).
#[derive(Clone, Debug, PartialEq)]
pub struct StylizedSpecular {
    pub shape: HighlightShape,
    /// Highlight size, in `0..=1`: the region where `1 - N·H <= size`.
    pub size: f32,
    /// Soft edge width, in `0..=1`.
    pub feather: f32,
    /// Linear RGB in the working space, each `>= 0`.
    pub color: [f32; 3],
    /// Multiplier on the highlight, `>= 0`; independent of the light's strength.
    pub strength: f32,
    /// Steps instead of a single band: the response is `1 - (1 - N·H) / size` clamped to `0..=1`,
    /// and `palette` holds the multiplier of each step (`palette[0]` is outside the highlight).
    pub ramp: Option<ToonRamp>,
}

impl Default for StylizedSpecular {
    fn default() -> Self {
        Self {
            shape: HighlightShape::Band,
            size: 0.05,
            feather: 0.02,
            color: [1.0; 3],
            strength: 1.0,
            ramp: None,
        }
    }
}

impl StylizedSpecular {
    fn validate(&self) -> Result<(), StylizationError> {
        if !self.color.iter().all(|c| c.is_finite() && *c >= 0.0) {
            return Err(StylizationError::OutOfRange("specular.color"));
        }
        if !(self.strength.is_finite() && self.strength >= 0.0) {
            return Err(StylizationError::OutOfRange("specular.strength"));
        }
        unit_range("specular.size", self.size)?;
        unit_range("specular.feather", self.feather)?;
        let angle_ok = |a: f32| (-180.0..=180.0).contains(&a);
        match self.shape {
            HighlightShape::Band => {}
            HighlightShape::Ellipse { stretch, angle } => {
                if !(0.1..=10.0).contains(&stretch) {
                    return Err(StylizationError::OutOfRange("specular.stretch"));
                }
                if !angle_ok(angle) {
                    return Err(StylizationError::OutOfRange("specular.angle"));
                }
            }
            HighlightShape::Image { angle, .. } => {
                if !angle_ok(angle) {
                    return Err(StylizationError::OutOfRange("specular.angle"));
                }
            }
        }
        self.ramp.as_ref().map_or(Ok(()), ToonRamp::validate)
    }
}

/// Lines on silhouettes and creases, drawn in a post pass from the Depth, Normal, ID and Coverage
/// AOVs (REQ-STY-009, M8 item 10). Opacity comes from `HybridSurface::outline`.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct OutlineStyle {
    /// Linear RGB in the working space, each `>= 0`.
    pub color: [f32; 3],
    /// Line width in pixels, in `1..=8`; the line grows into the nearer object.
    pub width: f32,
    /// Relative depth difference to a neighbor that makes an outline, in `0..=1`.
    pub depth_threshold: f32,
    /// Angle in degrees between neighboring normals that makes a crease, in `0..=180`.
    pub crease_angle: f32,
    /// Edge anti-aliasing and threshold ramp width, in `0..=1` (0 is hard binary, 0.5 default).
    /// Suppresses temporal edge popping and crawling in animation (REQ-QA-003).
    pub smoothness: f32,
    /// World-space distance beyond which width attenuates as `distance_fade / depth`
    /// (`>= 0`; 0 disables distance attenuation).
    pub distance_fade: f32,
    /// Optional linear grayscale mask (red channel in `0..=1`) multiplying outline width by UV.
    pub width_mask: Option<ImageId>,
    /// Independent weight for outer silhouette and depth-jump lines (`0..=2`, default `1.0`).
    pub silhouette_weight: f32,
    /// Independent weight for same-object normal-crease lines (`0..=2`, default `1.0`).
    pub crease_weight: f32,
    /// Independent weight for material-ID and object-intersection boundaries (`0..=2`, default `0.0`).
    pub material_boundary_weight: f32,
    /// Stroke end tapering factor (`0..=1`, default `0.0`): sharpens shallow/ending edges.
    pub taper: f32,
    /// Procedural hand-drawn sketch coordinate perturbation in pixels (`0..=4`, default `0.0`).
    pub wobble_amplitude: f32,
    /// Spatial frequency of sketch wobble in inverse pixels (`0.01..=1.0`, default `0.08`).
    pub wobble_frequency: f32,
    /// Dry-brush / charcoal ink tooth modulation along strokes (`0..=1`, default `0.0`).
    pub grain_strength: f32,
}

impl Default for OutlineStyle {
    fn default() -> Self {
        Self {
            color: [0.0; 3],
            width: 2.0,
            depth_threshold: 0.05,
            crease_angle: 45.0,
            smoothness: 0.5,
            distance_fade: 0.0,
            width_mask: None,
            silhouette_weight: 1.0,
            crease_weight: 1.0,
            material_boundary_weight: 0.0,
            taper: 0.0,
            wobble_amplitude: 0.0,
            wobble_frequency: 0.08,
            grain_strength: 0.0,
        }
    }
}

impl OutlineStyle {
    fn validate(&self) -> Result<(), StylizationError> {
        if !self.color.iter().all(|c| c.is_finite() && *c >= 0.0) {
            return Err(StylizationError::OutOfRange("outline.color"));
        }
        if !(1.0..=8.0).contains(&self.width) {
            return Err(StylizationError::OutOfRange("outline.width"));
        }
        if !(0.0..=180.0).contains(&self.crease_angle) {
            return Err(StylizationError::OutOfRange("outline.crease_angle"));
        }
        unit_range("outline.depth_threshold", self.depth_threshold)?;
        unit_range("outline.smoothness", self.smoothness)?;
        if !(self.distance_fade.is_finite() && self.distance_fade >= 0.0) {
            return Err(StylizationError::OutOfRange("outline.distance_fade"));
        }
        for (name, v) in [
            ("outline.silhouette_weight", self.silhouette_weight),
            ("outline.crease_weight", self.crease_weight),
            (
                "outline.material_boundary_weight",
                self.material_boundary_weight,
            ),
        ] {
            if !(0.0..=2.0).contains(&v) {
                return Err(StylizationError::OutOfRange(name));
            }
        }
        unit_range("outline.taper", self.taper)?;
        if !(0.0..=4.0).contains(&self.wobble_amplitude) {
            return Err(StylizationError::OutOfRange("outline.wobble_amplitude"));
        }
        if !(0.01..=1.0).contains(&self.wobble_frequency) {
            return Err(StylizationError::OutOfRange("outline.wobble_frequency"));
        }
        unit_range("outline.grain_strength", self.grain_strength)?;
        Ok(())
    }
}

fn unit_range(name: &'static str, v: f32) -> Result<(), StylizationError> {
    if (0.0..=1.0).contains(&v) {
        Ok(())
    } else {
        Err(StylizationError::OutOfRange(name))
    }
}

/// Face SDF shadow controller (REQ-STY-009): replaces per-light diffuse response on a face with
/// a signed-distance threshold lookup so shadows stay clean under camera, light and head motion.
/// Samples `sdf_texture` (mirrored horizontally when the light is on the `-right` side) when set,
/// or uses the mesh's per-vertex `face_sdf` attribute (`1 - sdf` on the opposite side).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct FaceShadow {
    /// Optional 2D grayscale SDF texture (red channel in `0..=1`, authored for light on `+right`).
    /// When `None`, the mesh's per-vertex `face_sdf` attribute is used.
    pub sdf_texture: Option<ImageId>,
    /// Head forward axis in object space (default `[0, 0, 1]`).
    pub forward: [f32; 3],
    /// Head right axis in object space, orthogonalized against `forward` (default `[1, 0, 0]`).
    pub right: [f32; 3],
    /// Shadow tint multiplier in linear RGB (default `[0.5, 0.45, 0.5]`).
    pub shadow_color: [f32; 3],
    /// Soft edge width at the SDF threshold, in `0..=1`; 0 is a hard step (default `0.05`).
    pub feather: f32,
    /// Threshold shift in `-1..=1` (positive expands shadow, negative shrinks it; default `0.0`).
    pub offset: f32,
    /// Blend strength in `0..=1`, scaled by `HybridSurface::diffuse` (default `1.0`).
    pub strength: f32,
    /// Mirrors horizontal light-side detection (`true` flips left/right convention; default `false`).
    pub flip: bool,
}

impl Default for FaceShadow {
    fn default() -> Self {
        Self {
            sdf_texture: None,
            forward: [0.0, 0.0, 1.0],
            right: [1.0, 0.0, 0.0],
            shadow_color: [0.5, 0.45, 0.5],
            feather: 0.05,
            offset: 0.0,
            strength: 1.0,
            flip: false,
        }
    }
}

impl FaceShadow {
    fn validate(&self) -> Result<(), StylizationError> {
        let dot = |a: [f32; 3], b: [f32; 3]| a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
        let cross = |a: [f32; 3], b: [f32; 3]| {
            [
                a[1] * b[2] - a[2] * b[1],
                a[2] * b[0] - a[0] * b[2],
                a[0] * b[1] - a[1] * b[0],
            ]
        };
        if !self.forward.iter().all(|v| v.is_finite()) || dot(self.forward, self.forward) <= 1.0e-8
        {
            return Err(StylizationError::OutOfRange("face_shadow.forward"));
        }
        let c = cross(self.forward, self.right);
        if !self.right.iter().all(|v| v.is_finite()) || dot(c, c) <= 1.0e-8 {
            return Err(StylizationError::OutOfRange("face_shadow.right"));
        }
        if !self.shadow_color.iter().all(|c| c.is_finite() && *c >= 0.0) {
            return Err(StylizationError::OutOfRange("face_shadow.shadow_color"));
        }
        unit_range("face_shadow.feather", self.feather)?;
        if !(-1.0..=1.0).contains(&self.offset) {
            return Err(StylizationError::OutOfRange("face_shadow.offset"));
        }
        unit_range("face_shadow.strength", self.strength)
    }
}

/// Anisotropic Kajiya-Kay stylized hair highlight ("angel ring", REQ-STY-009) derived from the
/// mesh's UV `+V` strand direction, with optional tangent shift texture and secondary lobe.
/// Replaces the direct specular blended by `HybridSurface::specular`.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct HairHighlight {
    /// Primary highlight color in linear RGB, each `>= 0`.
    pub color: [f32; 3],
    /// Primary highlight strength, `>= 0`.
    pub strength: f32,
    /// Band half-width on `1 - sin(T, H)`, in `0..=1`.
    pub size: f32,
    /// Soft edge width of the band, in `0..=1`.
    pub feather: f32,
    /// Tangent shift along the surface normal for the primary lobe, in `-1..=1`.
    pub shift: f32,
    /// Optional grayscale shift texture (red channel centered at 0.5) for strand variation.
    pub shift_texture: Option<ImageId>,
    /// Amplitude of `shift_texture`, in `0..=2`.
    pub shift_scale: f32,
    /// Rotation of the strand tangent in the tangent plane, in `-180..=180` degrees (0 = UV +V).
    pub angle: f32,
    /// Secondary highlight color in linear RGB, each `>= 0`.
    pub secondary_color: [f32; 3],
    /// Secondary highlight strength, `>= 0`; 0 disables the secondary lobe.
    pub secondary_strength: f32,
    /// Tangent shift along the surface normal for the secondary lobe, in `-1..=1`.
    pub secondary_shift: f32,
}

impl Default for HairHighlight {
    fn default() -> Self {
        Self {
            color: [1.0; 3],
            strength: 1.0,
            size: 0.05,
            feather: 0.02,
            shift: 0.0,
            shift_texture: None,
            shift_scale: 0.2,
            angle: 0.0,
            secondary_color: [0.8, 0.7, 0.6],
            secondary_strength: 0.0,
            secondary_shift: 0.15,
        }
    }
}

impl HairHighlight {
    fn validate(&self) -> Result<(), StylizationError> {
        if !self.color.iter().all(|c| c.is_finite() && *c >= 0.0) {
            return Err(StylizationError::OutOfRange("hair_highlight.color"));
        }
        if !(self.strength.is_finite() && self.strength >= 0.0) {
            return Err(StylizationError::OutOfRange("hair_highlight.strength"));
        }
        unit_range("hair_highlight.size", self.size)?;
        unit_range("hair_highlight.feather", self.feather)?;
        if !(-1.0..=1.0).contains(&self.shift) {
            return Err(StylizationError::OutOfRange("hair_highlight.shift"));
        }
        if !(0.0..=2.0).contains(&self.shift_scale) {
            return Err(StylizationError::OutOfRange("hair_highlight.shift_scale"));
        }
        if !(-180.0..=180.0).contains(&self.angle) {
            return Err(StylizationError::OutOfRange("hair_highlight.angle"));
        }
        if !self
            .secondary_color
            .iter()
            .all(|c| c.is_finite() && *c >= 0.0)
        {
            return Err(StylizationError::OutOfRange(
                "hair_highlight.secondary_color",
            ));
        }
        if !(self.secondary_strength.is_finite() && self.secondary_strength >= 0.0) {
            return Err(StylizationError::OutOfRange(
                "hair_highlight.secondary_strength",
            ));
        }
        if !(-1.0..=1.0).contains(&self.secondary_shift) {
            return Err(StylizationError::OutOfRange(
                "hair_highlight.secondary_shift",
            ));
        }
        Ok(())
    }
}

/// Pattern kind for procedural ink hatching and manga screentone (`HatchLayer`).
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum HatchStyle {
    /// Three-stage tonal cross-hatching (primary, perpendicular, diagonal).
    #[default]
    CrossHatch,
    /// Manga circular halftone dot screentone driven by tonal luminance.
    Halftone,
    /// Single-direction parallel ink strokes that thicken in darker shadows.
    ParallelLines,
}

/// Coordinate space for `HatchLayer` strokes and halftone dots.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum HatchProjection {
    /// Screen-space pixel coordinates (classic print halftone / manga screentone).
    #[default]
    Screen,
    /// Surface UV coordinates (sticks to animated meshes without screen swimming).
    Uv,
}

/// Procedural tonal cross-hatching and manga halftone screentone layer.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct HatchLayer {
    pub style: HatchStyle,
    pub projection: HatchProjection,
    /// Ink color in linear RGB, each `>= 0`.
    pub ink_color: [f32; 3],
    /// Pattern density (cycles per 100 pixels in `Screen` mode, or per UV unit in `Uv` mode), in `1..=256`.
    pub density: f32,
    /// Pattern orientation in degrees, in `-180..=180`.
    pub angle: f32,
    /// Stroke or dot thickness factor, in `0.05..=0.95`.
    pub thickness: f32,
    /// Descending tonal luminance thresholds `[light, mid, dark]` in `0..=1` triggering denser ink.
    pub thresholds: [f32; 3],
    /// Blend strength of the ink pattern over diffuse + indirect shading, in `0..=1`.
    pub strength: f32,
    /// Optional paper-white lift in bright highlights above `thresholds[0]`, in `0..=1`.
    pub paper_boost: f32,
}

impl Default for HatchLayer {
    fn default() -> Self {
        Self {
            style: HatchStyle::CrossHatch,
            projection: HatchProjection::Screen,
            ink_color: [0.04, 0.04, 0.06],
            density: 16.0,
            angle: 45.0,
            thickness: 0.35,
            thresholds: [0.75, 0.45, 0.22],
            strength: 0.85,
            paper_boost: 0.0,
        }
    }
}

impl HatchLayer {
    fn validate(&self) -> Result<(), StylizationError> {
        if !self.ink_color.iter().all(|c| c.is_finite() && *c >= 0.0) {
            return Err(StylizationError::OutOfRange("hatch.ink_color"));
        }
        if !(1.0..=256.0).contains(&self.density) {
            return Err(StylizationError::OutOfRange("hatch.density"));
        }
        if !(-180.0..=180.0).contains(&self.angle) {
            return Err(StylizationError::OutOfRange("hatch.angle"));
        }
        if !(0.05..=0.95).contains(&self.thickness) {
            return Err(StylizationError::OutOfRange("hatch.thickness"));
        }
        for &t in &self.thresholds {
            unit_range("hatch.thresholds", t)?;
        }
        unit_range("hatch.strength", self.strength)?;
        unit_range("hatch.paper_boost", self.paper_boost)?;
        Ok(())
    }
}

/// Painterly / watercolor / Kuwahara brush & paper-grain stylization layer (`LAYER_PAINTERLY`).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct PainterlyLayer {
    /// Spatial frequency of procedural brush dabs (`2.0..=128.0`, default `24.0`).
    pub brush_scale: f32,
    /// Brush stroke / pigment-quantization strength (`0.0..=1.0`, default `0.45`).
    pub brush_strength: f32,
    /// Watercolor edge-pooling darkening along grazing silhouettes and brush rims (`0.0..=1.0`).
    pub watercolor_edge: f32,
    /// Canvas / cold-press paper tooth texture strength (`0.0..=1.0`, default `0.25`).
    pub paper_grain: f32,
    /// Warm-cool pigment bleed / granulation shift (`0.0..=1.0`, default `0.2`).
    pub pigment_bleed: f32,
    /// Overall layer blend opacity (`0.0..=1.0`, default `1.0`).
    pub opacity: f32,
}

impl Default for PainterlyLayer {
    fn default() -> Self {
        Self {
            brush_scale: 24.0,
            brush_strength: 0.45,
            watercolor_edge: 0.35,
            paper_grain: 0.25,
            pigment_bleed: 0.2,
            opacity: 1.0,
        }
    }
}

impl PainterlyLayer {
    fn validate(&self) -> Result<(), StylizationError> {
        if !(2.0..=128.0).contains(&self.brush_scale) {
            return Err(StylizationError::OutOfRange("painterly.brush_scale"));
        }
        unit_range("painterly.brush_strength", self.brush_strength)?;
        unit_range("painterly.watercolor_edge", self.watercolor_edge)?;
        unit_range("painterly.paper_grain", self.paper_grain)?;
        unit_range("painterly.pigment_bleed", self.pigment_bleed)?;
        unit_range("painterly.opacity", self.opacity)?;
        Ok(())
    }
}

#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct OutputChannels {
    /// Extra AOVs written besides the beauty pass.
    pub aovs: Vec<Aov>,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Aov {
    Albedo,
    Normal,
    Depth,
    ObjectId,
}

#[cfg(test)]
mod tests {
    use super::*;

    fn ramp() -> ToonRamp {
        ToonRamp {
            thresholds: vec![0.3, 0.7],
            feather: 0.05,
            palette: vec![[0.3; 3], [0.7; 3], [1.0; 3]],
            light_wrap: 0.0,
        }
    }

    #[test]
    fn accepts_valid_layers() {
        assert_eq!(
            StylizationLayer::HybridSurface(HybridSurface::TOON).validate(),
            Ok(())
        );
        assert_eq!(StylizationLayer::ToonRamp(ramp()).validate(), Ok(()));
    }

    #[test]
    fn shadow_palette_defaults_to_identity_and_rejects_bad_grades() {
        let ok = StylizationLayer::ShadowPalette(ShadowPalette::default());
        assert_eq!(ok.validate(), Ok(()));
        for adjust in [
            ColorAdjust {
                hue_shift: 181.0,
                ..Default::default()
            },
            ColorAdjust {
                saturation: -0.1,
                ..Default::default()
            },
            ColorAdjust {
                value: f32::NAN,
                ..Default::default()
            },
        ] {
            let layer = StylizationLayer::ShadowPalette(ShadowPalette {
                indirect: adjust,
                ..Default::default()
            });
            assert_eq!(
                layer.validate(),
                Err(StylizationError::OutOfRange("shadow.indirect"))
            );
        }
    }

    #[test]
    fn matcap_rejects_out_of_range_and_nan() {
        let mut scene = crate::Scene::new();
        let image = scene.add_image(crate::Image::new(1, 1, vec![[1.0; 3]]).unwrap());
        for v in [-0.1, 1.1, f32::NAN] {
            for (strength, albedo, field) in
                [(v, 0.0, "matcap.strength"), (1.0, v, "matcap.albedo")]
            {
                let layer = StylizationLayer::MatCap(MatCap {
                    image,
                    strength,
                    albedo,
                });
                assert_eq!(layer.validate(), Err(StylizationError::OutOfRange(field)));
            }
        }
    }

    #[test]
    fn hybrid_rejects_out_of_range_and_nan() {
        for v in [-0.1, 1.1, f32::NAN] {
            let h = HybridSurface {
                gi: v,
                ..Default::default()
            };
            assert_eq!(
                StylizationLayer::HybridSurface(h).validate(),
                Err(StylizationError::OutOfRange("hybrid.gi"))
            );
        }
    }

    #[test]
    fn toon_rejects_bad_ramp() {
        let check = |r: ToonRamp| StylizationLayer::ToonRamp(r).validate();
        let unsorted = ToonRamp {
            thresholds: vec![0.7, 0.3],
            ..ramp()
        };
        assert_eq!(
            check(unsorted),
            Err(StylizationError::OutOfRange("toon.thresholds"))
        );
        let short = ToonRamp {
            palette: vec![[1.0; 3]; 2],
            ..ramp()
        };
        assert_eq!(
            check(short),
            Err(StylizationError::PaletteLength {
                expected: 3,
                found: 2
            })
        );
        let negative = ToonRamp {
            palette: vec![[-1.0; 3]; 3],
            ..ramp()
        };
        assert_eq!(
            check(negative),
            Err(StylizationError::OutOfRange("toon.palette"))
        );
    }

    #[test]
    fn face_shadow_and_hair_highlight_validate_ranges() {
        assert_eq!(
            StylizationLayer::FaceShadow(FaceShadow::default()).validate(),
            Ok(())
        );
        assert_eq!(
            StylizationLayer::FaceShadow(FaceShadow {
                forward: [0.0; 3],
                ..Default::default()
            })
            .validate(),
            Err(StylizationError::OutOfRange("face_shadow.forward"))
        );
        assert_eq!(
            StylizationLayer::FaceShadow(FaceShadow {
                right: [0.0, 0.0, 1.0], // collinear with default forward
                ..Default::default()
            })
            .validate(),
            Err(StylizationError::OutOfRange("face_shadow.right"))
        );
        assert_eq!(
            StylizationLayer::FaceShadow(FaceShadow {
                offset: 1.5,
                ..Default::default()
            })
            .validate(),
            Err(StylizationError::OutOfRange("face_shadow.offset"))
        );

        assert_eq!(
            StylizationLayer::HairHighlight(HairHighlight::default()).validate(),
            Ok(())
        );
        assert_eq!(
            StylizationLayer::HairHighlight(HairHighlight {
                shift_scale: 3.0,
                ..Default::default()
            })
            .validate(),
            Err(StylizationError::OutOfRange("hair_highlight.shift_scale"))
        );
        assert_eq!(
            StylizationLayer::HairHighlight(HairHighlight {
                angle: 200.0,
                ..Default::default()
            })
            .validate(),
            Err(StylizationError::OutOfRange("hair_highlight.angle"))
        );
        assert_eq!(
            StylizationLayer::HairHighlight(HairHighlight {
                secondary_strength: -0.1,
                ..Default::default()
            })
            .validate(),
            Err(StylizationError::OutOfRange(
                "hair_highlight.secondary_strength"
            ))
        );
    }
}
