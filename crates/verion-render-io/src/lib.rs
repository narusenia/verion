//! Scene input and image output. glTF types stay inside this crate (ADR-0003).

pub mod cryptomatte;
mod exr_out;
mod gltf_anim;
mod gltf_import;
mod hdri;
mod stylization_ext;
pub mod volume_io;

pub use exr_out::{ExrAovs, ExrError, ExrFrame, ExrLighting, GradeInfo, RenderInfo, write_exr};
pub use gltf_anim::SceneAnimation;
pub use gltf_import::{
    Error, Import, load_gltf, load_gltf_in, load_gltf_slice, load_gltf_slice_in,
};
pub use hdri::{HdriError, load_hdri};
pub use stylization_ext::{ResolveTexture, parse_json as parse_stylization_json};
pub use volume_io::{VolumeIoError, load_volume, parse_nvdb_float, parse_vvol, write_vvol};
