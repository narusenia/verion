//! Scene IR: the renderer's internal scene representation, independent of any
//! input format or GPU API (REQ-CORE-001).

mod color;
mod ies;
mod image;
mod material;
mod mesh;
mod particles;
mod scene;
mod shading;
mod volume;

pub use color::{ColorSpace, Oetf, OutputTransform, ToneMap};
pub use ies::{HORIZONTAL as IES_HORIZONTAL, IesError, IesProfile, VERTICAL as IES_VERTICAL};
pub use image::{Image, ImageError};
pub use material::{
    Aov, BaseBsdf, ColorAdjust, FaceShadow, HairHighlight, HatchLayer, HatchProjection, HatchStyle,
    HighlightShape, HybridSurface, MatCap, Material, OutlineStyle, OutputChannels, RimLight,
    ShadowPalette, StylizationError, StylizationLayer, StylizedSpecular, ToonRamp,
};
pub use mesh::{Mesh, MeshError};
pub use particles::{Particle, ParticleAttr, ParticleSet, ParticleShape, particle_transform};
pub use scene::{
    Camera, Changes, FrameTime, IDENTITY, ImageId, Instance, InstanceId, Light, LightExtra,
    LightId, MaterialId, MeshId, ParticleSetId, PrevFrame, Revisions, Scene, SceneError,
    StylizationWorld, Transform, VolumeId,
};
pub use shading::{LIGHT_SLOTS, LightComponents, ShadingContext};
pub use volume::{MAX_VOXELS, Medium, Volume, VolumeError};
