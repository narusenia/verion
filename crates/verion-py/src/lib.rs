//! Python extension `verion`: builds the Scene IR from numpy arrays and renders it on the GPU
//! (REQ-DCC-001). The logic lives in the Rust core; this layer only converts types and keeps the
//! GPU on its own thread so a DCC's UI never waits on a render (ADR-0019).

mod engine;
mod scene;
mod settings;

use numpy::PyArrayMethods as _;
use pyo3::prelude::*;

/// Bumped when the Python API changes in a way the add-on must follow; the add-on refuses an
/// extension with another value (plugins/blender/verion_blender/native.py).
const ABI_VERSION: u32 = 2;

/// The first three channels of a `.hdr` or `.exr` file as float32 (H, W, 3), first row on top, in
/// linear Rec.709 (a Verion render-cli output, for tools that compare renders).
#[pyfunction]
fn read_image<'py>(py: Python<'py>, path: &str) -> PyResult<Bound<'py, numpy::PyArray3<f32>>> {
    let image = verion_render_io::load_hdri(path.as_ref(), verion_scene::ColorSpace::LinearRec709)
        .map_err(|e| pyo3::exceptions::PyValueError::new_err(format!("{path}: {e}")))?;
    let (w, h) = (image.width() as usize, image.height() as usize);
    let flat: Vec<f32> = image.pixels().iter().flatten().copied().collect();
    numpy::PyArray1::from_vec(py, flat).reshape([h, w, 3])
}

/// The OIDN library the host ships (Blender's own copy), tried after `VERION_OIDN_LIB`.
#[pyfunction]
fn set_oidn_library(path: &str) {
    verion_denoise::set_host_library(path);
}

/// Whether the Aerion real-time hybrid GI engine is built into this binary.
#[pyfunction]
fn aerion_available() -> bool {
    true
}

/// Cryptomatte v1.2 float32 ID for `name` (MurmurHash3_32 with finite exponent clamping).
#[pyfunction]
fn cryptomatte_hash(name: &str) -> f32 {
    verion_render_io::cryptomatte::hash_float(name)
}

/// Builds an `(H, W, 4)` float32 Cryptomatte rank-0 layer from 1-based `ids` (`0` = background).
#[pyfunction]
fn cryptomatte_layer<'py>(
    py: Python<'py>,
    ids: numpy::PyReadonlyArrayDyn<u32>,
    names: Vec<String>,
) -> PyResult<Bound<'py, numpy::PyArrayDyn<f32>>> {
    let a = ids.as_array();
    let shape: Vec<usize> = a.shape().iter().copied().chain([4]).collect();
    let raw: Vec<u32> = a.iter().copied().collect();
    let refs: Vec<&str> = names.iter().map(String::as_str).collect();
    let rgba = verion_render_io::cryptomatte::build_layer(&raw, &refs);
    let flat: Vec<f32> = rgba.iter().flatten().copied().collect();
    Ok(numpy::PyArray1::from_vec(py, flat)
        .reshape(shape)?
        .to_dyn()
        .clone())
}

/// Compact JSON Cryptomatte manifest for `names`.
#[pyfunction]
fn cryptomatte_manifest(names: Vec<String>) -> String {
    let refs: Vec<&str> = names.iter().map(String::as_str).collect();
    verion_render_io::cryptomatte::manifest_json(&refs)
}

/// Lists available `(display, view)` pairs and `looks` from an OpenColorIO `.ocio` config file.
#[pyfunction]
fn ocio_info<'py>(py: Python<'py>, path: &str) -> PyResult<Bound<'py, pyo3::types::PyDict>> {
    let cfg = verion_stylization::OcioConfig::from_file(std::path::Path::new(path))
        .map_err(pyo3::exceptions::PyValueError::new_err)?;
    let d = pyo3::types::PyDict::new(py);
    d.set_item("views", cfg.list_views())?;
    d.set_item("looks", cfg.list_looks())?;
    Ok(d)
}

#[pymodule]
fn verion(m: &Bound<'_, PyModule>) -> PyResult<()> {
    m.add_function(wrap_pyfunction!(set_oidn_library, m)?)?;
    m.add_function(wrap_pyfunction!(read_image, m)?)?;
    m.add_function(wrap_pyfunction!(aerion_available, m)?)?;
    m.add_function(wrap_pyfunction!(cryptomatte_hash, m)?)?;
    m.add_function(wrap_pyfunction!(cryptomatte_layer, m)?)?;
    m.add_function(wrap_pyfunction!(cryptomatte_manifest, m)?)?;
    m.add_function(wrap_pyfunction!(ocio_info, m)?)?;
    m.add_class::<scene::Scene>()?;
    m.add_class::<engine::Engine>()?;
    m.add_class::<engine::Job>()?;
    m.add("ABI_VERSION", ABI_VERSION)?;
    m.add("__version__", env!("CARGO_PKG_VERSION"))
}
