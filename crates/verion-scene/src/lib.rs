//! Scene IR: the renderer's internal scene representation, independent of any
//! input format or GPU API (REQ-CORE-001).

mod color;
mod curve;
mod ies;
mod image;
mod material;
mod mesh;
mod scene;
mod shader_graph;
mod shading;
mod subdiv;
mod volume;

pub use color::{ColorSpace, Oetf, OutputTransform, ToneMap};
pub use curve::{CurveSet, HairStrand};
pub use ies::{HORIZONTAL as IES_HORIZONTAL, IesError, IesProfile, VERTICAL as IES_VERTICAL};
pub use image::{Image, ImageError};
pub use material::{
    Aov, BaseBsdf, ColorAdjust, FaceShadow, HairHighlight, HighlightShape, HybridSurface, MatCap,
    Material, OutlineStyle, OutputChannels, RimLight, ShadowPalette, StylizationError,
    StylizationLayer, StylizedSpecular, ToonRamp,
};
pub use mesh::{Mesh, MeshError};
pub use scene::{
    Camera, Changes, FrameTime, IDENTITY, ImageId, Instance, InstanceId, Light, LightExtra,
    LightId, MaterialId, MeshId, PrevFrame, Revisions, Scene, SceneError, StylizationWorld,
    Transform, VolumeId, instance_flags,
};
pub use shader_graph::{
    CoordSpace, MathOp, MixMode, ShaderGraph, ShaderOp, ShaderOutput, VoronoiMode,
};
pub use shading::{LIGHT_SLOTS, LightComponents, ShadingContext};
pub use subdiv::{
    displace_mesh, displace_mesh_image, recompute_smooth_normals, subdivide_catmull_clark,
    subdivide_loop,
};
pub use volume::{VolumeError, VolumeGrid, blackbody_rgb};
