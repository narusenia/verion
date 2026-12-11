use std::{ffi::CStr, ptr};

use verion_capi::*;

fn c_err() -> String {
    // SAFETY: `verion_last_error` returns a valid NUL-terminated static or thread-local C string.
    unsafe { CStr::from_ptr(verion_last_error()) }
        .to_string_lossy()
        .into_owned()
}

#[test]
fn abi_version_and_error_reporting() {
    assert_eq!(verion_abi_version(), VERION_CAPI_ABI_VERSION);
    let mut scene: *mut VerionScene = ptr::null_mut();
    // SAFETY: all pointers and sizes passed to the C ABI in this test are valid.
    unsafe {
        let st = verion_scene_create(VerionColorSpace::LinearRec709, ptr::null_mut());
        assert_eq!(st, VerionStatus::NullPointer);
        assert!(c_err().contains("out_scene"));

        let st = verion_scene_create(VerionColorSpace::LinearRec709, &mut scene);
        assert_eq!(st, VerionStatus::Ok);
        assert!(!scene.is_null());
        assert_eq!(c_err(), "");

        let mut idx = 0usize;
        let st = verion_scene_add_hdri(scene, c"/nonexistent/sky.hdr".as_ptr(), &mut idx);
        assert_eq!(st, VerionStatus::Io);
        assert!(!c_err().is_empty());

        verion_scene_destroy(scene);
    }
}

#[test]
fn builds_scene_and_renders_reference_and_stylized_frames() {
    let mut scene: *mut VerionScene = ptr::null_mut();
    // SAFETY: all pointers, slices, and lifetimes in this test obey the C API contract.
    unsafe {
        assert_eq!(
            verion_scene_create(VerionColorSpace::LinearRec709, &mut scene),
            VerionStatus::Ok
        );

        let positions: [f32; 12] = [
            -1.0, 0.0, -1.0, //
            1.0, 0.0, -1.0, //
            1.0, 0.0, 1.0, //
            -1.0, 0.0, 1.0, //
        ];
        let normals: [f32; 12] = [
            0.0, 1.0, 0.0, //
            0.0, 1.0, 0.0, //
            0.0, 1.0, 0.0, //
            0.0, 1.0, 0.0, //
        ];
        let uvs: [f32; 8] = [0.0, 0.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0];
        let indices: [u32; 6] = [0, 2, 1, 0, 3, 2];
        let mut mesh = 0usize;
        assert_eq!(
            verion_scene_add_mesh(
                scene,
                positions.as_ptr(),
                4,
                indices.as_ptr(),
                6,
                normals.as_ptr(),
                uvs.as_ptr(),
                &mut mesh,
            ),
            VerionStatus::Ok
        );

        let tex: [f32; 12] = [
            1.0, 0.2, 0.2, //
            0.2, 1.0, 0.2, //
            0.2, 0.2, 1.0, //
            0.8, 0.8, 0.2, //
        ];
        let mut img = 0usize;
        assert_eq!(
            verion_scene_add_image(scene, tex.as_ptr(), 2, 2, 3, &mut img),
            VerionStatus::Ok
        );

        let mut mat_desc = verion_material_desc_default();
        mat_desc.base_color = [1.0, 1.0, 1.0];
        mat_desc.base_color_texture = img as i32;
        mat_desc.stylization_json = c"{\"hybridSurface\":{\"diffuse\":1.0},\"toonRamp\":{\"thresholds\":[0.5],\"palette\":[[0.2,0.2,0.2],[1.0,1.0,1.0]],\"feather\":0.05}}".as_ptr();
        let mut mat = 0usize;
        assert_eq!(
            verion_scene_add_material(scene, &mat_desc, &mut mat),
            VerionStatus::Ok
        );
        assert_eq!(verion_scene_warning_count(scene), 0);

        let xform: [f32; 12] = [
            1.0, 0.0, 0.0, 0.0, //
            0.0, 1.0, 0.0, 0.0, //
            0.0, 0.0, 1.0, 0.0, //
        ];
        let mut inst = 0usize;
        assert_eq!(
            verion_scene_add_instance(scene, mesh, mat, xform.as_ptr(), &mut inst),
            VerionStatus::Ok
        );

        let mut light_desc = verion_light_desc_default(VerionLightKind::Point);
        light_desc.position = [0.0, 2.0, 0.0];
        light_desc.intensity = 20.0;
        let mut light = 0usize;
        assert_eq!(
            verion_scene_add_light(scene, &light_desc, &mut light),
            VerionStatus::Ok
        );

        let cam = VerionCameraDesc {
            transform: [
                1.0,
                0.0,
                0.0,
                0.0, //
                0.0,
                0.70710677,
                0.70710677,
                2.0, //
                0.0,
                -0.70710677,
                0.70710677,
                2.0, //
            ],
            vertical_fov: 0.8,
            focus_distance: 1.0,
            aperture_radius: 0.0,
            shift: [0.0, 0.0],
        };
        assert_eq!(verion_scene_set_camera(scene, &cam), VerionStatus::Ok);

        let mut stats = VerionSceneStats::default();
        assert_eq!(verion_scene_stats(scene, &mut stats), VerionStatus::Ok);
        assert_eq!(stats.meshes, 1);
        assert_eq!(stats.images, 1);
        assert_eq!(stats.materials, 1);
        assert_eq!(stats.instances, 1);
        assert_eq!(stats.lights, 1);
        assert_eq!(stats.triangles, 2);

        let mut engine: *mut VerionEngine = ptr::null_mut();
        let st = verion_engine_create(scene, &mut engine);
        if st != VerionStatus::Ok {
            verion_scene_destroy(scene);
            return;
        }

        // Reference render
        let ref_settings = verion_render_settings_default(VerionMode::Reference, 32, 24, 4);
        let mut job: *mut VerionJob = ptr::null_mut();
        assert_eq!(
            verion_engine_start(engine, &ref_settings, false, &mut job),
            VerionStatus::Ok
        );
        assert!(verion_job_wait(job, -1));
        assert!(verion_job_done(job));
        assert_eq!(verion_job_samples(job), 4);

        let mut frame: *mut VerionFrame = ptr::null_mut();
        assert_eq!(verion_job_result(job, &mut frame), VerionStatus::Ok);
        assert_eq!(verion_frame_width(frame), 32);
        assert_eq!(verion_frame_height(frame), 24);
        assert_eq!(verion_frame_samples(frame), 4);
        assert!(verion_frame_physical(frame));
        assert!(!verion_frame_combined(frame).is_null());
        assert!(!verion_frame_normal(frame).is_null());
        assert!(!verion_frame_albedo(frame).is_null());
        assert!(!verion_frame_depth(frame).is_null());
        assert!(!verion_frame_object_id(frame).is_null());
        assert!(!verion_frame_material_id(frame).is_null());
        assert!(!verion_frame_coverage(frame).is_null());
        assert!(verion_frame_direct_diffuse(frame).is_null());

        let mut second: *mut VerionFrame = ptr::null_mut();
        assert_eq!(
            verion_job_result(job, &mut second),
            VerionStatus::AlreadyTaken
        );
        assert!(second.is_null());

        verion_frame_destroy(frame);
        verion_job_destroy(job);

        // Stylized render (GPU path without lighting AOV readback)
        let sty_settings = verion_render_settings_default(VerionMode::Stylized, 32, 24, 4);
        assert_eq!(
            verion_engine_start(engine, &sty_settings, false, &mut job),
            VerionStatus::Ok
        );
        assert_eq!(verion_job_result(job, &mut frame), VerionStatus::Ok);
        assert!(!verion_frame_physical(frame));
        assert!(verion_frame_direct_diffuse(frame).is_null());

        let rgb = std::slice::from_raw_parts(verion_frame_combined(frame), 32 * 24 * 3);
        assert!(rgb.iter().all(|v| v.is_finite() && *v >= 0.0));
        assert!(rgb.iter().any(|&v| v > 0.0));

        verion_frame_destroy(frame);
        verion_job_destroy(job);

        // Stylized render with explicit lighting AOV readback
        let mut sty_aovs = verion_render_settings_default(VerionMode::Stylized, 32, 24, 4);
        sty_aovs.lighting_aovs = true;
        assert_eq!(
            verion_engine_start(engine, &sty_aovs, false, &mut job),
            VerionStatus::Ok
        );
        assert_eq!(verion_job_result(job, &mut frame), VerionStatus::Ok);
        assert!(!verion_frame_physical(frame));
        assert!(!verion_frame_direct_diffuse(frame).is_null());
        assert!(!verion_frame_indirect_diffuse(frame).is_null());
        assert!(!verion_frame_specular(frame).is_null());
        assert!(!verion_frame_transmission(frame).is_null());
        assert!(!verion_frame_emission(frame).is_null());
        assert!(!verion_frame_visibility(frame).is_null());

        verion_frame_destroy(frame);
        verion_job_destroy(job);

        // Aerion real-time GI render + seamless round-trip back to Verion Reference PT
        assert_eq!(verion_aerion_available(), cfg!(target_os = "macos"));
        let mut ae_settings = verion_render_settings_default(VerionMode::Interactive, 32, 24, 4);
        ae_settings.engine = VerionBackendEngine::Aerion;
        ae_settings.aerion_render_scale = 1.0;
        ae_settings.aerion_settle_frames = 4;
        if verion_aerion_available() {
            assert_eq!(
                verion_engine_start(engine, &ae_settings, false, &mut job),
                VerionStatus::Ok
            );
            assert_eq!(verion_job_result(job, &mut frame), VerionStatus::Ok);
            assert!(!verion_frame_physical(frame));
            let ae_rgb = std::slice::from_raw_parts(verion_frame_combined(frame), 32 * 24 * 3);
            assert!(ae_rgb.iter().all(|v| v.is_finite() && *v >= 0.0));
            assert!(ae_rgb.iter().any(|&v| v > 0.0));
            let mut jstats = VerionJobStats::default();
            assert_eq!(verion_job_stats(job, &mut jstats), VerionStatus::Ok);
            assert!(jstats.has_gpu_ms && jstats.gpu_ms > 0.0);
            verion_frame_destroy(frame);
            verion_job_destroy(job);

            // Round-trip back to Verion Reference PT on the same engine.
            let rt_ref = verion_render_settings_default(VerionMode::Reference, 32, 24, 4);
            assert_eq!(
                verion_engine_start(engine, &rt_ref, false, &mut job),
                VerionStatus::Ok
            );
            assert_eq!(verion_job_result(job, &mut frame), VerionStatus::Ok);
            assert!(verion_frame_physical(frame));
            verion_frame_destroy(frame);
            verion_job_destroy(job);
        } else {
            assert_eq!(
                verion_engine_start(engine, &ae_settings, false, &mut job),
                VerionStatus::InvalidArgument
            );
        }

        verion_engine_destroy(engine);
        verion_scene_destroy(scene);
    }
}
