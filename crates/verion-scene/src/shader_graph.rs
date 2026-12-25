//! GPU Procedural Shader Node Graph IR (Cycles / MaterialX-compatible).
//!
//! A `ShaderGraph` is a flat list of register-machine instructions (`r[0..16]`, each a `float4`)
//! evaluated on the GPU per hit when `BaseBsdf::shader_graph` is `Some(...)`. Materials without
//! a shader graph pay zero GPU overhead via the `shaderGraphCompiled` specialization constant.

/// Texture coordinate space read by `ShaderOp::TexCoord`.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
#[repr(u8)]
pub enum CoordSpace {
    WorldPos = 0,
    ObjectPos = 1,
    Uv0 = 2,
    Normal = 3,
    Incoming = 4,
}

/// Cellular Voronoi evaluation mode (`ShaderOp::Voronoi3D`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
#[repr(u8)]
pub enum VoronoiMode {
    F1 = 0,
    SmoothF1 = 1,
    DistanceToEdge = 2,
}

/// Blend mode for `ShaderOp::Mix`.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
#[repr(u8)]
pub enum MixMode {
    Mix = 0,
    Multiply = 1,
    Add = 2,
    Screen = 3,
}

/// Scalar/component math operations (`ShaderOp::Math`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
#[repr(u8)]
pub enum MathOp {
    Add = 0,
    Sub = 1,
    Mul = 2,
    Div = 3,
    Pow = 4,
    Sin = 5,
    Cos = 6,
    Abs = 7,
    Clamp01 = 8,
    OneMinus = 9,
    Min = 10,
    Max = 11,
    Fract = 12,
    SplatX = 13,
}

/// BSDF socket written by `ShaderOp::Output`.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
#[repr(u8)]
pub enum ShaderOutput {
    BaseColor = 0,
    Roughness = 1,
    Metallic = 2,
    Emission = 3,
}

/// One procedural shader graph instruction operating on `float4` registers `0..16`.
#[derive(Clone, Debug, PartialEq)]
pub enum ShaderOp {
    /// Loads a geometric attribute (`WorldPos`, `ObjectPos`, `Uv0`, `Normal`, `Incoming`).
    TexCoord { dst: u8, space: CoordSpace },
    /// Applies affine 3D scaling and translation: `dst = src * scale + offset`.
    Mapping {
        dst: u8,
        src: u8,
        scale: [f32; 3],
        offset: [f32; 3],
    },
    /// Loads a constant `float4` value into `dst`.
    Const { dst: u8, value: [f32; 4] },
    /// Multi-octave 3D fBm Perlin-style noise with optional domain distortion.
    /// Writes `(fac, col.r, col.g, col.b)` into `dst`.
    Noise3D {
        dst: u8,
        coord: u8,
        scale: f32,
        detail: f32,
        roughness: f32,
        distortion: f32,
    },
    /// 3D cellular Voronoi (`F1`, `SmoothF1`, `DistanceToEdge`).
    /// Writes `(dist, cell_r, cell_g, cell_b)` into `dst`.
    Voronoi3D {
        dst: u8,
        coord: u8,
        scale: f32,
        randomness: f32,
        mode: VoronoiMode,
    },
    /// Cycles-style procedural Wave texture (bands or concentric rings with fBm distortion).
    /// Writes `(fac, fac, fac, 1.0)` into `dst`.
    Wave {
        dst: u8,
        coord: u8,
        scale: f32,
        distortion: f32,
        detail: f32,
        rings: bool,
    },
    /// 3D procedural checkerboard mixing `color_a` and `color_b`.
    Checker {
        dst: u8,
        coord: u8,
        scale: f32,
        color_a: [f32; 3],
        color_b: [f32; 3],
    },
    /// 2-stop linear or smoothstep color ramp mapping `src.x` from `[pos0, pos1]` to RGB.
    ColorRamp {
        dst: u8,
        src: u8,
        pos0: f32,
        color0: [f32; 3],
        pos1: f32,
        color1: [f32; 3],
        smooth: bool,
    },
    /// Blends registers `a` and `b` using scalar factor `fac.x` (or constant `fac_const` if `fac == 255`).
    Mix {
        dst: u8,
        a: u8,
        b: u8,
        fac: u8,
        fac_const: f32,
        mode: MixMode,
    },
    /// Component-wise math on `a` and `b` (or constant `val` when `b == 255`).
    Math {
        dst: u8,
        a: u8,
        b: u8,
        val: f32,
        op: MathOp,
    },
    /// Exact dielectric Fresnel at current shading normal & outgoing ray (`dst = float4(F)`).
    Fresnel { dst: u8, ior: f32 },
    /// Cycles Light Path node: `dst = (isCameraRay, isDiffuseRay, isGlossyRay, isTransmissionRay)`.
    LightPath { dst: u8 },
    /// Procedural 3D central finite-difference noise bump perturbing the shading normal `n`.
    BumpNoise {
        coord: u8,
        scale: f32,
        detail: f32,
        strength: f32,
    },
    /// Writes register `src` into a material BSDF socket (`BaseColor`, `Roughness`, `Metallic`, `Emission`).
    Output {
        target: ShaderOutput,
        src: u8,
        strength: f32,
    },
}

/// A compiled procedural shader node graph attached to a `BaseBsdf`.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct ShaderGraph {
    pub ops: Vec<ShaderOp>,
}

impl ShaderGraph {
    pub fn new(ops: Vec<ShaderOp>) -> Self {
        Self { ops }
    }

    /// Veined Carrara / Nero marble using 3D Wave + fBm distortion + ColorRamp + micro-bump.
    pub fn procedural_marble(base_rgb: [f32; 3], vein_rgb: [f32; 3], scale: f32) -> Self {
        Self::new(vec![
            ShaderOp::TexCoord {
                dst: 0,
                space: CoordSpace::ObjectPos,
            },
            ShaderOp::Wave {
                dst: 1,
                coord: 0,
                scale,
                distortion: 5.5,
                detail: 4.0,
                rings: false,
            },
            ShaderOp::ColorRamp {
                dst: 2,
                src: 1,
                pos0: 0.18,
                color0: vein_rgb,
                pos1: 0.72,
                color1: base_rgb,
                smooth: true,
            },
            ShaderOp::Output {
                target: ShaderOutput::BaseColor,
                src: 2,
                strength: 1.0,
            },
            // Subtle roughness variation: veins slightly rougher than polished stone.
            ShaderOp::ColorRamp {
                dst: 3,
                src: 1,
                pos0: 0.15,
                color0: [0.22; 3],
                pos1: 0.75,
                color1: [0.07; 3],
                smooth: true,
            },
            ShaderOp::Output {
                target: ShaderOutput::Roughness,
                src: 3,
                strength: 1.0,
            },
            ShaderOp::BumpNoise {
                coord: 0,
                scale: scale * 3.5,
                detail: 3.0,
                strength: 0.04,
            },
        ])
    }

    /// Concentric ringed procedural wood grain with stretched fiber coordinates and bump.
    pub fn procedural_wood(light_rgb: [f32; 3], dark_rgb: [f32; 3], scale: f32) -> Self {
        Self::new(vec![
            ShaderOp::TexCoord {
                dst: 0,
                space: CoordSpace::ObjectPos,
            },
            ShaderOp::Mapping {
                dst: 1,
                src: 0,
                scale: [1.0, 0.22, 1.0],
                offset: [0.3, 0.0, -0.2],
            },
            ShaderOp::Wave {
                dst: 2,
                coord: 1,
                scale,
                distortion: 3.2,
                detail: 4.0,
                rings: true,
            },
            ShaderOp::ColorRamp {
                dst: 3,
                src: 2,
                pos0: 0.12,
                color0: dark_rgb,
                pos1: 0.82,
                color1: light_rgb,
                smooth: true,
            },
            ShaderOp::Output {
                target: ShaderOutput::BaseColor,
                src: 3,
                strength: 1.0,
            },
            ShaderOp::ColorRamp {
                dst: 4,
                src: 2,
                pos0: 0.1,
                color0: [0.42; 3],
                pos1: 0.85,
                color1: [0.24; 3],
                smooth: true,
            },
            ShaderOp::Output {
                target: ShaderOutput::Roughness,
                src: 4,
                strength: 1.0,
            },
            ShaderOp::BumpNoise {
                coord: 1,
                scale: scale * 6.0,
                detail: 3.0,
                strength: 0.06,
            },
        ])
    }

    /// Cellular Voronoi fractured stone / dragon-scale shader with dark crevices & glowing or matte ridges.
    pub fn procedural_voronoi_stone(
        stone_rgb: [f32; 3],
        crevice_rgb: [f32; 3],
        scale: f32,
    ) -> Self {
        Self::new(vec![
            ShaderOp::TexCoord {
                dst: 0,
                space: CoordSpace::ObjectPos,
            },
            ShaderOp::Voronoi3D {
                dst: 1,
                coord: 0,
                scale,
                randomness: 0.9,
                mode: VoronoiMode::DistanceToEdge,
            },
            ShaderOp::ColorRamp {
                dst: 2,
                src: 1,
                pos0: 0.02,
                color0: crevice_rgb,
                pos1: 0.16,
                color1: stone_rgb,
                smooth: true,
            },
            ShaderOp::Output {
                target: ShaderOutput::BaseColor,
                src: 2,
                strength: 1.0,
            },
            ShaderOp::ColorRamp {
                dst: 3,
                src: 1,
                pos0: 0.02,
                color0: [0.85; 3],
                pos1: 0.18,
                color1: [0.28; 3],
                smooth: true,
            },
            ShaderOp::Output {
                target: ShaderOutput::Roughness,
                src: 3,
                strength: 1.0,
            },
            ShaderOp::BumpNoise {
                coord: 0,
                scale: scale * 2.5,
                detail: 4.0,
                strength: 0.14,
            },
        ])
    }

    /// 3D procedural checkerboard shader.
    pub fn procedural_checker(color_a: [f32; 3], color_b: [f32; 3], scale: f32) -> Self {
        Self::new(vec![
            ShaderOp::TexCoord {
                dst: 0,
                space: CoordSpace::WorldPos,
            },
            ShaderOp::Checker {
                dst: 1,
                coord: 0,
                scale,
                color_a,
                color_b,
            },
            ShaderOp::Output {
                target: ShaderOutput::BaseColor,
                src: 1,
                strength: 1.0,
            },
        ])
    }
}
