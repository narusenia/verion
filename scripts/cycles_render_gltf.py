"""Headless Blender Cycles (Metal/GPU) glTF renderer for 1:1 comparisons against Verion.

Imports a glTF/GLB with exact vertical FOV camera matching, radiometric light calibration,
optional equirectangular HDRI, and outputs a linear float32 OpenEXR plus render timing JSON.

Usage:
  Blender --background --python scripts/cycles_render_gltf.py -- \
    --scene scenes/caustics_showcase.gltf --output out.exr \
    --width 1280 --height 720 --spp 128 --max-depth 10 [--hdri env.hdr] [--metrics out.json]
"""
import argparse
import json
import math
import os
import sys
import time

import bpy


def parse_args():
    argv = sys.argv
    args_list = argv[argv.index("--") + 1 :] if "--" in argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--scene", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--width", type=int, default=1280)
    p.add_argument("--height", type=int, default=720)
    p.add_argument("--spp", type=int, default=128)
    p.add_argument("--max-depth", type=int, default=8)
    p.add_argument("--hdri", default=None)
    p.add_argument("--indirect-clamp", type=float, default=0.0)
    p.add_argument("--denoise", action="store_true")
    p.add_argument("--metrics", default=None)
    return p.parse_args(args_list)


def configure_metal_cycles(scene, args):
    scene.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    for dev_type in ("METAL", "OPTIX", "CUDA", "HIP"):
        try:
            prefs.compute_device_type = dev_type
            prefs.get_devices()
            gpus = [d for d in prefs.devices if d.type == dev_type]
            if gpus:
                for d in prefs.devices:
                    d.use = d.type == dev_type
                scene.cycles.device = "GPU"
                break
        except Exception:
            continue
    else:
        scene.cycles.device = "CPU"

    c = scene.cycles
    c.samples = args.spp
    c.use_adaptive_sampling = False
    c.use_denoising = bool(args.denoise)
    c.max_bounces = args.max_depth
    c.diffuse_bounces = args.max_depth
    c.glossy_bounces = args.max_depth
    c.transmission_bounces = args.max_depth
    c.transparent_max_bounces = args.max_depth
    c.volume_bounces = min(args.max_depth, 4)
    c.caustics_reflective = True
    c.caustics_refractive = True
    c.blur_glossy = 0.0
    c.sample_clamp_direct = 0.0
    c.sample_clamp_indirect = args.indirect_clamp

    r = scene.render
    r.resolution_x = args.width
    r.resolution_y = args.height
    r.resolution_percentage = 100
    r.image_settings.file_format = "OPEN_EXR"
    r.image_settings.color_mode = "RGB"
    r.image_settings.color_depth = "32"
    r.image_settings.exr_codec = "ZIP"
    r.filepath = os.path.abspath(args.output)


def setup_world(scene, hdri_path):
    world = bpy.data.worlds.new("CompareWorld")
    scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputWorld")
    bg = nt.nodes.new("ShaderNodeBackground")
    bg.inputs["Strength"].default_value = 1.0
    nt.links.new(bg.outputs["Background"], out.inputs["Surface"])

    if hdri_path:
        env = nt.nodes.new("ShaderNodeTexEnvironment")
        env.image = bpy.data.images.load(os.path.abspath(hdri_path))
        tc = nt.nodes.new("ShaderNodeTexCoord")
        mp = nt.nodes.new("ShaderNodeMapping")
        # Align Blender Z-up equirectangular longitude with Verion Y-up glTF convention.
        mp.inputs["Rotation"].default_value = (0.0, 0.0, -math.pi * 0.5)
        nt.links.new(tc.outputs["Generated"], mp.inputs["Vector"])
        nt.links.new(mp.outputs["Vector"], env.inputs["Vector"])
        nt.links.new(env.outputs["Color"], bg.inputs["Color"])
    else:
        bg.inputs["Color"].default_value = (0.0, 0.0, 0.0, 1.0)


def calibrate_imported_lights():
    """With `export_import_convert_lighting_mode='RAW'`, glTF `intensity` (W/sr for Point/Spot,
    W/m^2 for Directional) is copied verbatim into `light.energy`. In Cycles, Point/Spot `energy`
    is total radiant flux (Watts = 4*pi * intensity) while SUN `energy` is irradiance (W/m^2)."""
    for light in bpy.data.lights:
        if light.type in ("POINT", "SPOT"):
            light.energy = float(light.energy) * 4.0 * math.pi
            # Match glTF punctual delta lights (0 radius)
            light.shadow_soft_size = 0.0
        elif light.type == "SUN":
            light.angle = 0.0


def main():
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene

    bpy.ops.import_scene.gltf(
        filepath=os.path.abspath(args.scene),
        export_import_convert_lighting_mode="RAW",
    )
    calibrate_imported_lights()
    setup_world(scene, args.hdri)
    configure_metal_cycles(scene, args)

    cams = [o for o in bpy.data.objects if o.type == "CAMERA"]
    if cams:
        cam = cams[0]
        scene.camera = cam
        # glTF cameras specify vertical FOV; ensure Blender keeps exact vertical FOV across aspects.
        cam.data.sensor_fit = "VERTICAL"
    else:
        # Mirror Verion's `Scene::frame_camera()`: compute world AABB in glTF Y-up space,
        # place camera at `(cx, cy, cz + r / sin(0.4) * 1.05)` looking down `-z_gltf` (`+y_blender`),
        # with `vertical_fov = 0.8` rad.
        from mathutils import Vector

        lo = [float("inf")] * 3
        hi = [float("-inf")] * 3
        bpy.context.view_layer.update()
        for obj in bpy.data.objects:
            if obj.type != "MESH":
                continue
            mw = obj.matrix_world
            for v in obj.data.vertices:
                wp = mw @ v.co
                # Blender (x, y, z) -> glTF (x, z, -y)
                gx, gy, gz = wp.x, wp.z, -wp.y
                lo[0], hi[0] = min(lo[0], gx), max(hi[0], gx)
                lo[1], hi[1] = min(lo[1], gy), max(hi[1], gy)
                lo[2], hi[2] = min(lo[2], gz), max(hi[2], gz)
        c = [(lo[a] + hi[a]) * 0.5 for a in range(3)]
        r = math.sqrt(sum((hi[a] - lo[a]) ** 2 for a in range(3))) * 0.5
        vfov = 0.8
        dist = r / math.sin(vfov * 0.5) * 1.05
        # glTF camera pos `(c[0], c[1], c[2] + dist)` -> Blender `(c[0], -(c[2] + dist), c[1])`
        cam_data = bpy.data.cameras.new("AutoFrameCam")
        cam_data.sensor_fit = "VERTICAL"
        cam_data.sensor_height = 24.0
        cam_data.lens = 24.0 / (2.0 * math.tan(vfov * 0.5))
        cam_data.clip_start = 0.001
        cam_data.clip_end = 10000.0
        cam = bpy.data.objects.new("AutoFrameCam", cam_data)
        scene.collection.objects.link(cam)
        cam.location = Vector((c[0], -(c[2] + dist), c[1]))
        # Default Blender camera looks down -Z with +Y up; rotate +90deg around X -> looks +Y, +Z up.
        cam.rotation_euler = (math.pi * 0.5, 0.0, 0.0)
        scene.camera = cam

    os.makedirs(os.path.dirname(os.path.abspath(args.output)), exist_ok=True)
    t0 = time.perf_counter()
    bpy.ops.render.render(write_still=True)
    elapsed = time.perf_counter() - t0

    if args.metrics:
        os.makedirs(os.path.dirname(os.path.abspath(args.metrics)), exist_ok=True)
        with open(args.metrics, "w") as f:
            json.dump({"render_s": elapsed, "spp": args.spp, "width": args.width, "height": args.height}, f)
    print(f"CYCLES_DONE {args.output} ({elapsed:.2f}s)")


if __name__ == "__main__":
    main()
