//! C ABI wrapper for `verion_scene::Scene` (`VerionScene`).

use std::{
    ffi::{CString, c_char},
    sync::{Arc, Mutex, MutexGuard},
};

use verion_scene::{
    BaseBsdf, Camera, FrameTime, IesProfile, Image, ImageId, Instance, Light, Material, Mesh,
    Scene as CoreScene, StylizationWorld, Transform,
};

use crate::types::{
    ApiError, VerionCameraDesc, VerionColorSpace, VerionFrameTime, VerionLightDesc,
    VerionLightKind, VerionMaterialDesc, VerionSceneStats, VerionStatus, cstr_to_str,
    opt_cstr_to_str, run_ffi, slice_from_raw,
};

/// Opaque thread-safe scene handle shared with `VerionEngine`.
pub struct VerionScene {
    pub(crate) inner: Arc<Mutex<CoreScene>>,
    warnings: Mutex<Vec<CString>>,
}

impl VerionScene {
    pub(crate) fn lock(&self) -> MutexGuard<'_, CoreScene> {
        self.inner.lock().unwrap_or_else(|p| p.into_inner())
    }

    fn push_warnings(&self, w: impl IntoIterator<Item = String>) {
        let mut dst = self.warnings.lock().unwrap_or_else(|p| p.into_inner());
        for msg in w {
            dst.push(CString::new(msg.replace('\0', " ")).unwrap_or_default());
        }
    }
}

unsafe fn scene_ref<'a>(scene: *const VerionScene) -> Result<&'a VerionScene, ApiError> {
    if scene.is_null() {
        return Err(ApiError::null("scene"));
    }
    // SAFETY: caller guarantees `scene` is a valid non-null `VerionScene` pointer.
    Ok(unsafe { &*scene })
}

unsafe fn write_out<T>(out: *mut T, value: T, what: &str) -> Result<(), ApiError> {
    if out.is_null() {
        return Err(ApiError::null(what));
    }
    // SAFETY: caller guarantees `out` points to writable aligned storage for `T`.
    unsafe { *out = value };
    Ok(())
}

fn image_id(s: &CoreScene, index: i32, what: &str) -> Result<Option<ImageId>, ApiError> {
    if index < 0 {
        return Ok(None);
    }
    let idx = index as usize;
    s.image_ids()
        .get(idx)
        .copied()
        .map(Some)
        .ok_or_else(|| ApiError::index(format!("{what}: no image {index}")))
}

fn groups3(floats: &[f32]) -> Vec<[f32; 3]> {
    floats.as_chunks::<3>().0.to_vec()
}

fn groups2(floats: &[f32]) -> Vec<[f32; 2]> {
    floats.as_chunks::<2>().0.to_vec()
}

fn transform_from_12(floats: &[f32]) -> Transform {
    std::array::from_fn(|r| std::array::from_fn(|c| floats[r * 4 + c]))
}

unsafe fn mesh_from(
    positions: *const f32,
    vertex_count: usize,
    indices: *const u32,
    index_count: usize,
    normals: *const f32,
    uvs: *const f32,
) -> Result<Mesh, ApiError> {
    // SAFETY: caller guarantees `positions` holds `vertex_count * 3` floats, `indices` holds
    // `index_count` u32s, and non-null `normals`/`uvs` match `vertex_count`.
    let pos = unsafe { slice_from_raw(positions, vertex_count * 3, "positions") }?;
    let idx = unsafe { slice_from_raw(indices, index_count, "indices") }?;
    let norm = if normals.is_null() {
        None
    } else {
        Some(groups3(unsafe {
            slice_from_raw(normals, vertex_count * 3, "normals")
        }?))
    };
    let uv = if uvs.is_null() {
        None
    } else {
        Some(groups2(unsafe {
            slice_from_raw(uvs, vertex_count * 2, "uvs")
        }?))
    };
    Mesh::new(groups3(pos), norm, uv, idx.to_vec()).map_err(ApiError::invalid)
}

unsafe fn corner_mesh_from(
    positions: *const f32,
    vertex_count: usize,
    tri_vertices: *const u32,
    index_count: usize,
    normals: *const f32,
    uvs: *const f32,
) -> Result<Mesh, ApiError> {
    // SAFETY: caller guarantees buffers match `vertex_count` and `index_count` corners.
    let pos = unsafe { slice_from_raw(positions, vertex_count * 3, "positions") }?;
    let tri = unsafe { slice_from_raw(tri_vertices, index_count, "tri_vertices") }?;
    let norm = if normals.is_null() {
        None
    } else {
        Some(groups3(unsafe {
            slice_from_raw(normals, index_count * 3, "normals")
        }?))
    };
    let uv = if uvs.is_null() {
        None
    } else {
        Some(groups2(unsafe {
            slice_from_raw(uvs, index_count * 2, "uvs")
        }?))
    };
    Mesh::from_corners(&groups3(pos), tri, norm.as_deref(), uv.as_deref())
        .map_err(ApiError::invalid)
}

unsafe fn material_from(
    s: &CoreScene,
    desc: &VerionMaterialDesc,
    warnings: &mut Vec<String>,
) -> Result<Material, ApiError> {
    let base = BaseBsdf {
        base_color: desc.base_color,
        metallic: desc.metallic,
        roughness: desc.roughness,
        transmission: desc.transmission,
        ior: desc.ior,
        clearcoat: desc.clearcoat,
        clearcoat_roughness: desc.clearcoat_roughness,
        sheen_color: desc.sheen_color,
        sheen_roughness: desc.sheen_roughness,
        dispersion: desc.dispersion,
        opacity: desc.opacity.clamp(0.0, 1.0),
        emission: desc.emission,
        normal_scale: desc.normal_scale,
        subsurface: desc.subsurface.clamp(0.0, 1.0),
        subsurface_radius: desc.subsurface_radius,
        volume_absorption: desc.volume_absorption,
        volume_density: desc.volume_density.max(0.0),
        anisotropy: desc.anisotropy.clamp(0.0, 1.0),
        anisotropy_rotation: desc.anisotropy_rotation,
        base_color_texture: image_id(s, desc.base_color_texture, "base_color_texture")?,
        metallic_roughness_texture: image_id(
            s,
            desc.metallic_roughness_texture,
            "metallic_roughness_texture",
        )?,
        emission_texture: image_id(s, desc.emission_texture, "emission_texture")?,
        normal_texture: image_id(s, desc.normal_texture, "normal_texture")?,
        opacity_texture: image_id(s, desc.opacity_texture, "opacity_texture")?,
        anisotropy_texture: image_id(s, desc.anisotropy_texture, "anisotropy_texture")?,
        clearcoat_texture: image_id(s, desc.clearcoat_texture, "clearcoat_texture")?,
        clearcoat_roughness_texture: image_id(
            s,
            desc.clearcoat_roughness_texture,
            "clearcoat_roughness_texture",
        )?,
        sheen_color_texture: image_id(s, desc.sheen_color_texture, "sheen_color_texture")?,
        sheen_roughness_texture: image_id(
            s,
            desc.sheen_roughness_texture,
            "sheen_roughness_texture",
        )?,
        transmission_texture: image_id(s, desc.transmission_texture, "transmission_texture")?,
        subsurface_texture: image_id(s, desc.subsurface_texture, "subsurface_texture")?,
        use_vertex_color: desc.use_vertex_color,
        base_color_uv_set: desc.base_color_uv_set.min(1),
        ..BaseBsdf::default()
    };
    // SAFETY: `stylization_json` and `stylization_images` are validated if non-null.
    let json = unsafe { opt_cstr_to_str(desc.stylization_json, "stylization_json") }?;
    let images = unsafe {
        slice_from_raw(
            desc.stylization_images,
            desc.stylization_image_count,
            "stylization_images",
        )
    }?;
    let mut layers = Vec::new();
    if let Some(text) = json {
        let mut resolve = |i: usize| -> Result<Option<ImageId>, String> {
            let idx = *images
                .get(i)
                .ok_or_else(|| format!("texture {i} is not in stylization_images"))?;
            s.image_ids()
                .get(idx as usize)
                .copied()
                .map(Some)
                .ok_or_else(|| format!("no image {idx}"))
        };
        let (parsed, w) =
            verion_render_io::parse_stylization_json(text, s.working_space(), &mut resolve)
                .map_err(ApiError::invalid)?;
        for l in &parsed {
            l.validate()
                .map_err(|e| ApiError::invalid(format!("{e:?}")))?;
        }
        warnings.extend(w);
        layers = parsed;
    }
    Ok(Material {
        base,
        stylization: layers,
        ..Default::default()
    })
}

fn light_from(s: &CoreScene, desc: &VerionLightDesc) -> Result<Light, ApiError> {
    Ok(match desc.kind {
        VerionLightKind::Point => Light::Point {
            position: desc.position,
            color: desc.color,
            intensity: desc.intensity,
        },
        VerionLightKind::Directional => Light::Directional {
            direction: desc.direction,
            color: desc.color,
            intensity: desc.intensity,
        },
        VerionLightKind::Spot => Light::Spot {
            position: desc.position,
            direction: desc.direction,
            color: desc.color,
            intensity: desc.intensity,
            inner_cone: desc.inner_cone,
            outer_cone: desc.outer_cone,
        },
        VerionLightKind::Environment => Light::Environment {
            color: desc.color.map(|c| c * desc.intensity),
        },
        VerionLightKind::EnvironmentMap => {
            let image = image_id(s, desc.image, "light.image")?
                .ok_or_else(|| ApiError::invalid("an environment_map light needs image >= 0"))?;
            Light::EnvironmentMap {
                image,
                scale: desc.intensity,
            }
        }
    })
}

/// Creates an empty `VerionScene`.
///
/// # Safety
/// `out_scene` must be a valid non-null pointer to writable storage.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_create(
    working_space: VerionColorSpace,
    out_scene: *mut *mut VerionScene,
) -> VerionStatus {
    run_ffi(|| {
        let mut s = CoreScene::new();
        s.set_working_space(working_space.into());
        let boxed = Box::new(VerionScene {
            inner: Arc::new(Mutex::new(s)),
            warnings: Mutex::default(),
        });
        // SAFETY: `write_out` checks `out_scene` for null.
        unsafe { write_out(out_scene, Box::into_raw(boxed), "out_scene") }
    })
}

/// Loads a `.gltf` / `.glb` scene from `path`.
///
/// # Safety
/// `path` must be a valid NUL-terminated UTF-8 string and `out_scene` must be writable.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_from_gltf(
    path: *const c_char,
    working_space: VerionColorSpace,
    out_scene: *mut *mut VerionScene,
) -> VerionStatus {
    run_ffi(|| {
        if out_scene.is_null() {
            return Err(ApiError::null("out_scene"));
        }
        // SAFETY: `path` is checked for null and valid UTF-8.
        let path_str = unsafe { cstr_to_str(path, "path") }?;
        let import = verion_render_io::load_gltf_in(path_str.as_ref(), working_space.into())
            .map_err(|e| ApiError::new(VerionStatus::Io, format!("load {path_str}: {e}")))?;
        let warnings: Vec<CString> = import
            .warnings
            .into_iter()
            .map(|w| CString::new(w.replace('\0', " ")).unwrap_or_default())
            .collect();
        let boxed = Box::new(VerionScene {
            inner: Arc::new(Mutex::new(import.scene)),
            warnings: Mutex::new(warnings),
        });
        // SAFETY: `out_scene` was checked above.
        unsafe { *out_scene = Box::into_raw(boxed) };
        Ok(())
    })
}

/// Destroys a `VerionScene` (no-op if `NULL`).
///
/// # Safety
/// `scene` must be `NULL` or a pointer returned by `verion_scene_create` / `verion_scene_from_gltf`
/// that has not yet been destroyed.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_destroy(scene: *mut VerionScene) {
    if !scene.is_null() {
        // SAFETY: `scene` came from `Box::into_raw` and is destroyed once.
        drop(unsafe { Box::from_raw(scene) });
    }
}

/// Returns the number of accumulated warnings on `scene`.
///
/// # Safety
/// `scene` must be `NULL` or a valid `VerionScene` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_warning_count(scene: *const VerionScene) -> usize {
    if scene.is_null() {
        return 0;
    }
    // SAFETY: `scene` is non-null.
    let s = unsafe { &*scene };
    s.warnings.lock().unwrap_or_else(|p| p.into_inner()).len()
}

/// Returns a NUL-terminated warning string at `index`, or `NULL` if out of range.
/// The returned pointer remains valid until `verion_scene_clear_warnings` or `verion_scene_destroy`.
///
/// # Safety
/// `scene` must be `NULL` or a valid `VerionScene` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_warning_at(
    scene: *const VerionScene,
    index: usize,
) -> *const c_char {
    if scene.is_null() {
        return std::ptr::null();
    }
    // SAFETY: `scene` is non-null.
    let s = unsafe { &*scene };
    let guard = s.warnings.lock().unwrap_or_else(|p| p.into_inner());
    guard.get(index).map_or(std::ptr::null(), |c| c.as_ptr())
}

/// Clears all warnings stored on `scene`.
///
/// # Safety
/// `scene` must be `NULL` or a valid `VerionScene` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_clear_warnings(scene: *mut VerionScene) {
    if !scene.is_null() {
        // SAFETY: `scene` is non-null.
        let s = unsafe { &*scene };
        s.warnings.lock().unwrap_or_else(|p| p.into_inner()).clear();
    }
}

/// Adds an indexed triangle mesh to `scene`.
///
/// # Safety
/// `scene` and `out_index` must be valid pointers; `positions` (`vertex_count * 3`), `indices`
/// (`index_count`), and non-null `normals` (`vertex_count * 3`) / `uvs` (`vertex_count * 2`) must
/// be valid for reads.
#[unsafe(no_mangle)]
#[allow(clippy::too_many_arguments)]
pub unsafe extern "C" fn verion_scene_add_mesh(
    scene: *mut VerionScene,
    positions: *const f32,
    vertex_count: usize,
    indices: *const u32,
    index_count: usize,
    normals: *const f32,
    uvs: *const f32,
    out_index: *mut usize,
) -> VerionStatus {
    run_ffi(|| {
        if out_index.is_null() {
            return Err(ApiError::null("out_index"));
        }
        // SAFETY: `scene`, `positions`, `indices`, `normals`, `uvs` follow C API contract.
        let s_ref = unsafe { scene_ref(scene) }?;
        let mesh =
            unsafe { mesh_from(positions, vertex_count, indices, index_count, normals, uvs) }?;
        let mut s = s_ref.lock();
        s.add_mesh(mesh);
        let idx = s.meshes().len() - 1;
        // SAFETY: `out_index` was checked above.
        unsafe { *out_index = idx };
        Ok(())
    })
}

/// Replaces mesh `index` in `scene`.
///
/// # Safety
/// Pointer requirements match `verion_scene_add_mesh`.
#[unsafe(no_mangle)]
#[allow(clippy::too_many_arguments)]
pub unsafe extern "C" fn verion_scene_set_mesh(
    scene: *mut VerionScene,
    index: usize,
    positions: *const f32,
    vertex_count: usize,
    indices: *const u32,
    index_count: usize,
    normals: *const f32,
    uvs: *const f32,
) -> VerionStatus {
    run_ffi(|| {
        // SAFETY: pointers follow C API contract.
        let s_ref = unsafe { scene_ref(scene) }?;
        let mesh =
            unsafe { mesh_from(positions, vertex_count, indices, index_count, normals, uvs) }?;
        let mut s = s_ref.lock();
        let id = s
            .mesh_id(index)
            .ok_or_else(|| ApiError::index(format!("no mesh {index}")))?;
        s.set_mesh(id, mesh);
        Ok(())
    })
}

/// Adds a mesh from per-corner attributes (welding equal corners).
///
/// # Safety
/// `scene` and `out_index` must be valid pointers; `positions` (`vertex_count * 3`),
/// `tri_vertices` (`index_count`), and non-null `normals` (`index_count * 3`) / `uvs`
/// (`index_count * 2`) must be valid for reads.
#[unsafe(no_mangle)]
#[allow(clippy::too_many_arguments)]
pub unsafe extern "C" fn verion_scene_add_mesh_corners(
    scene: *mut VerionScene,
    positions: *const f32,
    vertex_count: usize,
    tri_vertices: *const u32,
    index_count: usize,
    normals: *const f32,
    uvs: *const f32,
    out_index: *mut usize,
) -> VerionStatus {
    run_ffi(|| {
        if out_index.is_null() {
            return Err(ApiError::null("out_index"));
        }
        // SAFETY: pointers follow C API contract.
        let s_ref = unsafe { scene_ref(scene) }?;
        let mesh = unsafe {
            corner_mesh_from(
                positions,
                vertex_count,
                tri_vertices,
                index_count,
                normals,
                uvs,
            )
        }?;
        let mut s = s_ref.lock();
        s.add_mesh(mesh);
        let idx = s.meshes().len() - 1;
        // SAFETY: `out_index` was checked above.
        unsafe { *out_index = idx };
        Ok(())
    })
}

/// Replaces mesh `index` from per-corner attributes.
///
/// # Safety
/// Pointer requirements match `verion_scene_add_mesh_corners`.
#[unsafe(no_mangle)]
#[allow(clippy::too_many_arguments)]
pub unsafe extern "C" fn verion_scene_set_mesh_corners(
    scene: *mut VerionScene,
    index: usize,
    positions: *const f32,
    vertex_count: usize,
    tri_vertices: *const u32,
    index_count: usize,
    normals: *const f32,
    uvs: *const f32,
) -> VerionStatus {
    run_ffi(|| {
        // SAFETY: pointers follow C API contract.
        let s_ref = unsafe { scene_ref(scene) }?;
        let mesh = unsafe {
            corner_mesh_from(
                positions,
                vertex_count,
                tri_vertices,
                index_count,
                normals,
                uvs,
            )
        }?;
        let mut s = s_ref.lock();
        let id = s
            .mesh_id(index)
            .ok_or_else(|| ApiError::index(format!("no mesh {index}")))?;
        s.set_mesh(id, mesh);
        Ok(())
    })
}

/// Adds a linear RGB (`channels == 3`) or RGBA (`channels == 4`) float32 image.
///
/// # Safety
/// `scene` and `out_index` must be valid; `pixels` must hold `width * height * channels` floats.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_add_image(
    scene: *mut VerionScene,
    pixels: *const f32,
    width: u32,
    height: u32,
    channels: u32,
    out_index: *mut usize,
) -> VerionStatus {
    run_ffi(|| {
        if out_index.is_null() {
            return Err(ApiError::null("out_index"));
        }
        if !(channels == 3 || channels == 4) {
            return Err(ApiError::invalid("channels must be 3 (RGB) or 4 (RGBA)"));
        }
        // SAFETY: `scene` is checked; `pixels` must hold `width * height * channels` floats.
        let s_ref = unsafe { scene_ref(scene) }?;
        let total = width as usize * height as usize * channels as usize;
        let flat = unsafe { slice_from_raw(pixels, total, "pixels") }?;
        let px = match channels {
            3 => flat.as_chunks::<3>().0.to_vec(),
            4 => flat
                .as_chunks::<4>()
                .0
                .iter()
                .map(|p| [p[0], p[1], p[2]])
                .collect(),
            _ => unreachable!(),
        };
        let image = Image::new(width, height, px).map_err(ApiError::invalid)?;
        let mut s = s_ref.lock();
        s.add_image(image);
        let idx = s.images().len() - 1;
        // SAFETY: `out_index` was checked above.
        unsafe { *out_index = idx };
        Ok(())
    })
}

/// Loads an equirectangular `.hdr` / `.exr` image into the scene's working color space.
///
/// # Safety
/// `scene` and `out_index` must be valid; `path` must be a valid NUL-terminated UTF-8 string.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_add_hdri(
    scene: *mut VerionScene,
    path: *const c_char,
    out_index: *mut usize,
) -> VerionStatus {
    run_ffi(|| {
        if out_index.is_null() {
            return Err(ApiError::null("out_index"));
        }
        // SAFETY: `scene` and `path` are validated.
        let s_ref = unsafe { scene_ref(scene) }?;
        let path_str = unsafe { cstr_to_str(path, "path") }?;
        let mut s = s_ref.lock();
        let image = verion_render_io::load_hdri(path_str.as_ref(), s.working_space())
            .map_err(|e| ApiError::new(VerionStatus::Io, format!("hdri {path_str}: {e}")))?;
        s.add_image(image);
        let idx = s.images().len() - 1;
        // SAFETY: `out_index` was checked above.
        unsafe { *out_index = idx };
        Ok(())
    })
}

/// Adds a material from `desc`.
///
/// # Safety
/// `scene`, `desc` (and any non-null pointers inside `desc`), and `out_index` must be valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_add_material(
    scene: *mut VerionScene,
    desc: *const VerionMaterialDesc,
    out_index: *mut usize,
) -> VerionStatus {
    run_ffi(|| {
        if desc.is_null() {
            return Err(ApiError::null("desc"));
        }
        if out_index.is_null() {
            return Err(ApiError::null("out_index"));
        }
        // SAFETY: `scene` and `desc` are non-null.
        let s_ref = unsafe { scene_ref(scene) }?;
        let desc_ref = unsafe { &*desc };
        let mut w = Vec::new();
        let idx = {
            let mut s = s_ref.lock();
            let mat = unsafe { material_from(&s, desc_ref, &mut w) }?;
            s.add_material(mat);
            s.materials().len() - 1
        };
        s_ref.push_warnings(w);
        // SAFETY: `out_index` was checked above.
        unsafe { *out_index = idx };
        Ok(())
    })
}

/// Replaces material `index` in `scene`.
///
/// # Safety
/// `scene` and `desc` (plus any non-null pointers inside `desc`) must be valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_set_material(
    scene: *mut VerionScene,
    index: usize,
    desc: *const VerionMaterialDesc,
) -> VerionStatus {
    run_ffi(|| {
        if desc.is_null() {
            return Err(ApiError::null("desc"));
        }
        // SAFETY: `scene` and `desc` are non-null.
        let s_ref = unsafe { scene_ref(scene) }?;
        let desc_ref = unsafe { &*desc };
        let mut w = Vec::new();
        {
            let mut s = s_ref.lock();
            let id = s
                .material_id(index)
                .ok_or_else(|| ApiError::index(format!("no material {index}")))?;
            let mat = unsafe { material_from(&s, desc_ref, &mut w) }?;
            s.set_material(id, mat);
        }
        s_ref.push_warnings(w);
        Ok(())
    })
}

/// Adds an instance referencing `mesh` and `material` with a 3x4 row-major transform.
///
/// # Safety
/// `scene`, `out_index`, and `transform_12` (12 floats) must be valid pointers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_add_instance(
    scene: *mut VerionScene,
    mesh: usize,
    material: usize,
    transform_12: *const f32,
    out_index: *mut usize,
) -> VerionStatus {
    run_ffi(|| {
        if out_index.is_null() {
            return Err(ApiError::null("out_index"));
        }
        // SAFETY: `scene` and `transform_12` (12 floats) are validated.
        let s_ref = unsafe { scene_ref(scene) }?;
        let t = transform_from_12(unsafe { slice_from_raw(transform_12, 12, "transform") }?);
        let mut s = s_ref.lock();
        let inst = Instance {
            mesh: s
                .mesh_id(mesh)
                .ok_or_else(|| ApiError::index(format!("no mesh {mesh}")))?,
            material: s
                .material_id(material)
                .ok_or_else(|| ApiError::index(format!("no material {material}")))?,
            transform: t,
        };
        s.add_instance(inst).map_err(ApiError::invalid)?;
        let idx = s.instances().len() - 1;
        // SAFETY: `out_index` was checked above.
        unsafe { *out_index = idx };
        Ok(())
    })
}

/// Replaces instance `index` in `scene`.
///
/// # Safety
/// `scene` and `transform_12` (12 floats) must be valid pointers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_set_instance(
    scene: *mut VerionScene,
    index: usize,
    mesh: usize,
    material: usize,
    transform_12: *const f32,
) -> VerionStatus {
    run_ffi(|| {
        // SAFETY: `scene` and `transform_12` (12 floats) are validated.
        let s_ref = unsafe { scene_ref(scene) }?;
        let t = transform_from_12(unsafe { slice_from_raw(transform_12, 12, "transform") }?);
        let mut s = s_ref.lock();
        let id = s
            .instance_id(index)
            .ok_or_else(|| ApiError::index(format!("no instance {index}")))?;
        let inst = Instance {
            mesh: s
                .mesh_id(mesh)
                .ok_or_else(|| ApiError::index(format!("no mesh {mesh}")))?,
            material: s
                .material_id(material)
                .ok_or_else(|| ApiError::index(format!("no material {material}")))?,
            transform: t,
        };
        s.set_instance(id, inst).map_err(ApiError::invalid)
    })
}

/// Sets light-linking receive mask on instance `index`.
///
/// # Safety
/// `scene` must be a valid `VerionScene` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_set_instance_light_mask(
    scene: *mut VerionScene,
    index: usize,
    mask: u32,
) -> VerionStatus {
    run_ffi(|| {
        // SAFETY: `scene` is checked.
        let s_ref = unsafe { scene_ref(scene) }?;
        let mut s = s_ref.lock();
        let id = s
            .instance_id(index)
            .ok_or_else(|| ApiError::index(format!("no instance {index}")))?;
        s.set_instance_light_mask(id, mask);
        Ok(())
    })
}

/// Sets light-linking emit mask on instance `index`.
///
/// # Safety
/// `scene` must be a valid `VerionScene` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_set_instance_emit_mask(
    scene: *mut VerionScene,
    index: usize,
    mask: u32,
) -> VerionStatus {
    run_ffi(|| {
        // SAFETY: `scene` is checked.
        let s_ref = unsafe { scene_ref(scene) }?;
        let mut s = s_ref.lock();
        let id = s
            .instance_id(index)
            .ok_or_else(|| ApiError::index(format!("no instance {index}")))?;
        s.set_instance_emit_mask(id, mask);
        Ok(())
    })
}

/// Sets ray visibility and matte flags (`VERION_INSTANCE_*` bitmask) on instance `index`.
///
/// # Safety
/// `scene` must be a valid `VerionScene` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_set_instance_flags(
    scene: *mut VerionScene,
    index: usize,
    flags: u8,
) -> VerionStatus {
    run_ffi(|| {
        // SAFETY: `scene` is checked.
        let s_ref = unsafe { scene_ref(scene) }?;
        let mut s = s_ref.lock();
        let id = s
            .instance_id(index)
            .ok_or_else(|| ApiError::index(format!("no instance {index}")))?;
        s.set_instance_flags(id, flags);
        Ok(())
    })
}

/// Sets area-light emission cone spread angle in radians (`pi` = full hemisphere) on instance `index`.
///
/// # Safety
/// `scene` must be a valid `VerionScene` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_set_instance_emitter_spread(
    scene: *mut VerionScene,
    index: usize,
    spread: f32,
) -> VerionStatus {
    run_ffi(|| {
        // SAFETY: `scene` is checked.
        let s_ref = unsafe { scene_ref(scene) }?;
        let mut s = s_ref.lock();
        let id = s
            .instance_id(index)
            .ok_or_else(|| ApiError::index(format!("no instance {index}")))?;
        s.set_instance_emitter_spread(id, spread);
        Ok(())
    })
}

/// Assigns emissive instance `index` to a light group (`0..8`).
///
/// # Safety
/// `scene` must be a valid `VerionScene` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_set_instance_light_group(
    scene: *mut VerionScene,
    index: usize,
    group: u8,
) -> VerionStatus {
    run_ffi(|| {
        // SAFETY: `scene` is checked.
        let s_ref = unsafe { scene_ref(scene) }?;
        let mut s = s_ref.lock();
        let id = s
            .instance_id(index)
            .ok_or_else(|| ApiError::index(format!("no instance {index}")))?;
        s.set_instance_light_group(id, group);
        Ok(())
    })
}

/// Adds a light to `scene`.
///
/// # Safety
/// `scene`, `desc`, and `out_index` must be valid pointers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_add_light(
    scene: *mut VerionScene,
    desc: *const VerionLightDesc,
    out_index: *mut usize,
) -> VerionStatus {
    run_ffi(|| {
        if desc.is_null() {
            return Err(ApiError::null("desc"));
        }
        if out_index.is_null() {
            return Err(ApiError::null("out_index"));
        }
        // SAFETY: `scene` and `desc` are non-null.
        let s_ref = unsafe { scene_ref(scene) }?;
        let desc_ref = unsafe { &*desc };
        let mut s = s_ref.lock();
        let l = light_from(&s, desc_ref)?;
        s.add_light(l);
        let idx = s.lights().len() - 1;
        // SAFETY: `out_index` was checked above.
        unsafe { *out_index = idx };
        Ok(())
    })
}

/// Replaces light `index` in `scene`.
///
/// # Safety
/// `scene` and `desc` must be valid pointers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_set_light(
    scene: *mut VerionScene,
    index: usize,
    desc: *const VerionLightDesc,
) -> VerionStatus {
    run_ffi(|| {
        if desc.is_null() {
            return Err(ApiError::null("desc"));
        }
        // SAFETY: `scene` and `desc` are non-null.
        let s_ref = unsafe { scene_ref(scene) }?;
        let desc_ref = unsafe { &*desc };
        let mut s = s_ref.lock();
        let id = s
            .light_id(index)
            .ok_or_else(|| ApiError::index(format!("no light {index}")))?;
        let l = light_from(&s, desc_ref)?;
        s.set_light(id, l);
        Ok(())
    })
}

/// Sets light-linking mask and optional IES profile on light `index`.
///
/// # Safety
/// `scene` must be valid; non-null `ies_text` must be NUL-terminated UTF-8 and non-null `frame_9`
/// must point to 9 floats.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_set_light_extra(
    scene: *mut VerionScene,
    index: usize,
    link_mask: u32,
    ies_text: *const c_char,
    frame_9: *const f32,
    ies_scale: f32,
) -> VerionStatus {
    run_ffi(|| {
        // SAFETY: `scene` and optional `ies_text` / `frame_9` are validated.
        let s_ref = unsafe { scene_ref(scene) }?;
        let text = unsafe { opt_cstr_to_str(ies_text, "ies_text") }?;
        let frame = if frame_9.is_null() {
            [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]]
        } else {
            let f = unsafe { slice_from_raw(frame_9, 9, "frame") }?;
            [[f[0], f[1], f[2]], [f[3], f[4], f[5]], [f[6], f[7], f[8]]]
        };
        let ies = match text {
            Some(t) => {
                let profile = IesProfile::parse(t).map_err(ApiError::invalid)?;
                let profile = profile.clone().scaled(profile.peak() * ies_scale);
                Some((Arc::new(profile), frame))
            }
            None => None,
        };
        let mut s = s_ref.lock();
        let id = s
            .light_id(index)
            .ok_or_else(|| ApiError::index(format!("no light {index}")))?;
        let mut extra = s.light_extra(id);
        extra.link_mask = link_mask;
        extra.ies = ies;
        s.set_light_extra(id, extra);
        Ok(())
    })
}

/// Sets soft-shadow radius (meters for point/spot, half-angle radians for directional) and
/// light group (`0..8`) on light `index`.
///
/// # Safety
/// `scene` must be a valid `VerionScene` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_set_light_radius_and_group(
    scene: *mut VerionScene,
    index: usize,
    radius: f32,
    light_group: u8,
) -> VerionStatus {
    run_ffi(|| {
        // SAFETY: `scene` is checked.
        let s_ref = unsafe { scene_ref(scene) }?;
        let mut s = s_ref.lock();
        let id = s
            .light_id(index)
            .ok_or_else(|| ApiError::index(format!("no light {index}")))?;
        let mut extra = s.light_extra(id);
        extra.radius = radius.max(0.0);
        extra.light_group = light_group.min(7);
        s.set_light_extra(id, extra);
        Ok(())
    })
}

/// Enables or disables transparent background film for camera rays that miss the scene.
///
/// # Safety
/// `scene` must be a valid `VerionScene` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_set_transparent_background(
    scene: *mut VerionScene,
    on: bool,
) -> VerionStatus {
    run_ffi(|| {
        // SAFETY: `scene` is checked.
        let s_ref = unsafe { scene_ref(scene) }?;
        s_ref.lock().set_transparent_background(on);
        Ok(())
    })
}

/// Assigns environment / sky lighting to light group `group` (`0..8`).
///
/// # Safety
/// `scene` must be a valid `VerionScene` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_set_env_light_group(
    scene: *mut VerionScene,
    group: u8,
) -> VerionStatus {
    run_ffi(|| {
        // SAFETY: `scene` is checked.
        let s_ref = unsafe { scene_ref(scene) }?;
        s_ref.lock().set_env_light_group(group);
        Ok(())
    })
}

/// Configures the virtual main light used by Toon stylization.
///
/// # Safety
/// `scene` must be valid; non-null `direction_3` must point to 3 floats.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_set_stylization_world(
    scene: *mut VerionScene,
    virtual_light: bool,
    direction_3: *const f32,
    strength: f32,
) -> VerionStatus {
    run_ffi(|| {
        if !strength.is_finite() || strength < 0.0 {
            return Err(ApiError::invalid(
                "strength must be finite and not negative",
            ));
        }
        // SAFETY: `scene` and optional `direction_3` are validated.
        let s_ref = unsafe { scene_ref(scene) }?;
        let direction = if direction_3.is_null() {
            None
        } else {
            let d = unsafe { slice_from_raw(direction_3, 3, "direction") }?;
            Some([d[0], d[1], d[2]])
        };
        s_ref.lock().set_stylization_world(StylizationWorld {
            virtual_light,
            direction,
            strength,
        });
        Ok(())
    })
}

/// Sets the camera of `scene`.
///
/// # Safety
/// `scene` and `desc` must be valid pointers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_set_camera(
    scene: *mut VerionScene,
    desc: *const VerionCameraDesc,
) -> VerionStatus {
    run_ffi(|| {
        if desc.is_null() {
            return Err(ApiError::null("desc"));
        }
        // SAFETY: `scene` and `desc` are non-null.
        let s_ref = unsafe { scene_ref(scene) }?;
        let d = unsafe { &*desc };
        let pixel_aspect = if d.pixel_aspect == 0.0 {
            1.0
        } else {
            d.pixel_aspect
        };
        if (!d.orthographic && !(d.vertical_fov > 0.0 && d.vertical_fov < std::f32::consts::PI))
            || (d.orthographic && (!d.ortho_scale.is_finite() || d.ortho_scale <= 0.0))
            || d.focus_distance <= 0.0
            || d.aperture_radius < 0.0
            || !d.clip_near.is_finite()
            || d.clip_near < 0.0
            || !d.clip_far.is_finite()
            || d.clip_far < 0.0
            || !pixel_aspect.is_finite()
            || pixel_aspect <= 0.0
        {
            return Err(ApiError::invalid("camera values out of range"));
        }
        let cam = Camera {
            shift: d.shift,
            transform: transform_from_12(&d.transform),
            vertical_fov: d.vertical_fov,
            focus_distance: d.focus_distance,
            aperture_radius: d.aperture_radius,
            orthographic: d.orthographic,
            ortho_scale: if d.ortho_scale > 0.0 {
                d.ortho_scale
            } else {
                4.0
            },
            clip_near: d.clip_near,
            clip_far: d.clip_far,
            aperture_blades: d.aperture_blades,
            aperture_rotation: d.aperture_rotation,
            pixel_aspect,
        };
        s_ref.lock().set_camera(cam);
        Ok(())
    })
}

/// Frames the camera on the scene bounds from `+Z`.
///
/// # Safety
/// `scene` must be a valid `VerionScene` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_frame_camera(scene: *mut VerionScene) -> VerionStatus {
    run_ffi(|| {
        // SAFETY: `scene` is checked.
        let s_ref = unsafe { scene_ref(scene) }?;
        s_ref.lock().frame_camera();
        Ok(())
    })
}

fn validate_frame_time(ft: &VerionFrameTime) -> Result<FrameTime, ApiError> {
    if !ft.time.is_finite()
        || !ft.shutter_open.is_finite()
        || !ft.shutter_close.is_finite()
        || ft.shutter_close < ft.shutter_open
    {
        return Err(ApiError::invalid("invalid frame time or shutter window"));
    }
    Ok(FrameTime::at(ft.frame, ft.time).with_shutter(ft.shutter_open, ft.shutter_close))
}

/// Sets the current frame time without capturing a previous-frame snapshot.
///
/// # Safety
/// `scene` and `frame_time` must be valid non-null pointers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_set_frame_time(
    scene: *mut VerionScene,
    frame_time: *const VerionFrameTime,
) -> VerionStatus {
    run_ffi(|| {
        if frame_time.is_null() {
            return Err(ApiError::null("frame_time"));
        }
        // SAFETY: `scene` and `frame_time` are validated.
        let s_ref = unsafe { scene_ref(scene) }?;
        let ft = validate_frame_time(unsafe { &*frame_time })?;
        s_ref.lock().set_frame_time(ft);
        Ok(())
    })
}

/// Snapshots the current camera and instance transforms as the previous frame, then advances
/// `frame_time` to `next`.
///
/// # Safety
/// `scene` and `next` must be valid non-null pointers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_advance_frame(
    scene: *mut VerionScene,
    next: *const VerionFrameTime,
) -> VerionStatus {
    run_ffi(|| {
        if next.is_null() {
            return Err(ApiError::null("next"));
        }
        // SAFETY: `scene` and `next` are validated.
        let s_ref = unsafe { scene_ref(scene) }?;
        let ft = validate_frame_time(unsafe { &*next })?;
        s_ref.lock().advance_frame(ft);
        Ok(())
    })
}

/// Drops the stored previous-frame snapshot on `scene`.
///
/// # Safety
/// `scene` must be a valid `VerionScene` pointer.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_reset_temporal_history(
    scene: *mut VerionScene,
) -> VerionStatus {
    run_ffi(|| {
        // SAFETY: `scene` is checked.
        let s_ref = unsafe { scene_ref(scene) }?;
        s_ref.lock().reset_temporal_history();
        Ok(())
    })
}

/// Queries counts of meshes, images, materials, instances, lights and triangles in `scene`.
///
/// # Safety
/// `scene` and `out_stats` must be valid pointers.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn verion_scene_stats(
    scene: *const VerionScene,
    out_stats: *mut VerionSceneStats,
) -> VerionStatus {
    run_ffi(|| {
        if out_stats.is_null() {
            return Err(ApiError::null("out_stats"));
        }
        // SAFETY: `scene` and `out_stats` are non-null.
        let s_ref = unsafe { scene_ref(scene) }?;
        let s = s_ref.lock();
        let triangles = s
            .instances()
            .iter()
            .map(|i| s.meshes()[i.mesh.index()].indices().len() / 3)
            .sum();
        let stats = VerionSceneStats {
            meshes: s.meshes().len(),
            images: s.images().len(),
            materials: s.materials().len(),
            instances: s.instances().len(),
            lights: s.lights().len(),
            triangles,
        };
        // SAFETY: `out_stats` was checked above.
        unsafe { *out_stats = stats };
        Ok(())
    })
}
