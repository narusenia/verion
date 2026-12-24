import weakref

import bpy
import gpu
from gpu_extras.batch import batch_for_shader
import numpy as np

from . import compat, cryptomatte, native
from .sync import Sync
from .viewport import View, Viewport


def render_size(scene):
    rd = scene.render
    s = rd.resolution_percentage / 100.0
    return max(1, int(rd.resolution_x * s)), max(1, int(rd.resolution_y * s))


# (Blender pass name, channels, key in the native result, flag on the view layer or None)
PASSES = [
    ("Depth", "Z", 1, "depth", "use_pass_z"),
    ("Normal", "XYZ", 3, "normal", "use_pass_normal"),
    ("DiffCol", "RGB", 3, "albedo", "use_pass_diffuse_color"),
    ("Emit", "RGB", 3, "emission", "use_pass_emit"),
    ("DiffDir", "RGB", 3, "direct_diffuse", "use_pass_diffuse_direct"),
    ("DiffInd", "RGB", 3, "indirect_diffuse", "use_pass_diffuse_indirect"),
    ("IndexOB", "X", 1, "object_id", "use_pass_object_index"),
    ("IndexMA", "X", 1, "material_id", "use_pass_material_index"),
]


class VerionRenderEngine(bpy.types.RenderEngine):
    bl_idname = "VERION"
    bl_label = "Verion"
    bl_use_preview = False
    # Blender's own shader nodes (Principled, ...): without this the Shader Editor is hidden for the engine.
    bl_use_shading_nodes_custom = False
    bl_use_postprocess = True

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.session = None
        self.viewport = None
        self.draw_data = None
        self._error = None
        self._seq_sync = None
        self._seq_engine = None
        self._seq_frame = None
        self._seq_size = None

    def __del__(self):
        try:
            self._close()
        except ReferenceError:
            pass  # the engine struct is already gone

    def _close(self):
        vp = getattr(self, "viewport", None)
        if vp is not None:
            vp.close()
            self.viewport = None
        eng = getattr(self, "_seq_engine", None)
        if eng is not None:
            eng.close()
            self._seq_engine = None
            self._seq_sync = None
            self._seq_frame = None
            self._seq_size = None

    def _warn(self, level, msg):
        self.report({level}, msg)

    # -- passes -----------------------------------------------------------------------------------

    def update_render_passes(self, scene=None, renderlayer=None):
        self.register_pass(scene, renderlayer, "Combined", 4, "RGBA", "COLOR")
        for kind, flag in cryptomatte.KINDS:
            if getattr(renderlayer, flag, False):
                self.register_pass(scene, renderlayer, f"Crypto{kind}00", 4, "RGBA", "COLOR")
        for name, chan, n, _key, flag in PASSES:
            if getattr(renderlayer, flag, False):
                self.register_pass(scene, renderlayer, name, n, chan, "VALUE" if n == 1 else "VECTOR" if chan == "XYZ" else "COLOR")
        for lg in list(getattr(renderlayer, "lightgroups", ()))[:8]:
            self.register_pass(scene, renderlayer, f"Combined_{lg.name}", 3, "RGB", "COLOR")

    # -- viewport ----------------------------------------------------------------------------------

    def view_update(self, context, depsgraph):
        try:
            if self.viewport is None:
                # A weak reference: the viewport must not keep the engine alive, or `__del__` (which frees
                # the GPU) waits for the cyclic GC and the next engine runs out of memory.
                warn = weakref.WeakMethod(self._warn)
                self.viewport = Viewport(native.load(), lambda level, msg: (w := warn()) and w(level, msg))
            view = View.from_region(context.region_data, context.region, depsgraph.scene)
            self.viewport.update(depsgraph, view, depsgraph.scene.verion)
            self._error = None
        except Exception as e:
            import traceback

            traceback.print_exc()
            self._error = str(e)
            self.report({"ERROR"}, f"Verion: {e}")
            self.tag_redraw()
            return
        self.tag_redraw()

    def view_draw(self, context, depsgraph):
        if self._error is not None:
            self.update_stats("Verion", f"Error: {self._error}")
        vp = self.viewport
        if vp is None:
            return
        scene = depsgraph.scene
        try:
            view = View.from_region(context.region_data, context.region, scene)
            if vp.resized(view, scene.verion):
                vp.update(depsgraph, view, scene.verion)  # view_update is not always called on a resize
            vp.set_view(view, scene.verion)
            vp.settle(scene.verion)
            if vp.poll() is not None or self.draw_data is None:
                self.draw_data = _upload(vp.image)
            status = f"Error: {self._error}" if self._error is not None else vp.status()
            self.update_stats("Verion", status)
        except Exception as e:
            import traceback

            traceback.print_exc()
            self._error = str(e)
            self.report({"ERROR"}, f"Verion: {e}")
            self.update_stats("Verion", f"Error: {e}")
            return
        if self.draw_data is not None:
            gpu.state.blend_set("ALPHA_PREMULT")
            self.bind_display_space_shader(scene)
            _draw(self.draw_data, context.region)
            self.unbind_display_space_shader()
            gpu.state.blend_set("NONE")
        if vp.job is not None and (vp.moving or vp.awaiting_handoff(scene.verion) or not vp.job.done()):
            self.tag_redraw()  # more frames or Aerion->Verion handoff are coming

    # -- final render -----------------------------------------------------------------------------

    def render(self, depsgraph):
        try:
            self._render(depsgraph)
        except Exception as e:  # an exception here takes Blender down in background mode
            import traceback

            traceback.print_exc()
            self.report({"ERROR"}, f"Verion: {e}")

    def _render(self, depsgraph):
        scene = depsgraph.scene
        settings = scene.verion
        width, height = render_size(scene)
        try:
            nat = native.load()
        except native.NativeError as e:
            self.report({"ERROR"}, str(e))
            return
        transparent = scene.render.film_transparent
        fps = max(1.0, scene.render.fps / max(scene.render.fps_base, 1e-6))
        frame_cur = int(scene.frame_current)
        time_cur = frame_cur / fps
        blur_active = settings.motion_blur and settings.shutter > 0.0
        shutter_half = (0.5 * settings.shutter / fps) if blur_active else 0.0
        layer = depsgraph.view_layer

        if blur_active and settings.shutter_steps > 1:
            result, sync = self._render_shutter_slices(
                nat, depsgraph, scene, settings, layer, width, height, transparent, fps, frame_cur
            )
            if result is None:
                return
            self._write(result, layer, scene, width, height, sync, transparent)
            self.update_progress(1.0)
            return

        reuse = (
            not blur_active
            and self._seq_engine is not None
            and self._seq_sync is not None
            and self._seq_size == (width, height)
            and self._seq_frame is not None
            and frame_cur == self._seq_frame + 1
        )
        if reuse:
            sync = self._seq_sync
            vscene = sync.scene
            vscene.advance_frame(max(0, frame_cur), time_cur, -shutter_half, shutter_half)
            vscene.set_transparent_background(transparent)
            if not sync.update(depsgraph):
                reuse = False
            else:
                sync.set_camera(depsgraph, scene.camera, width, height)
                engine = self._seq_engine

        if not reuse:
            if self._seq_engine is not None:
                self._seq_engine.close()
                self._seq_engine = None
                self._seq_sync = None
            self.update_stats("", "Verion: building the scene")
            sync = Sync(nat, self._warn)
            if blur_active:
                # 1-step camera motion blur: snapshot previous shutter-open camera, then advance.
                sub_f = frame_cur - settings.shutter
                f_int = int(np.floor(sub_f))
                self.frame_set(f_int, subframe=float(sub_f - f_int))
                vscene = sync.build(depsgraph, width, height)
                vscene.set_frame_time(max(0, f_int), sub_f / fps, 0.0, 0.0)
                self.frame_set(frame_cur, subframe=0.0)
                vscene.advance_frame(max(0, frame_cur), time_cur, 0.0, settings.shutter / fps)
                sync.update(depsgraph)
                sync.set_camera(depsgraph, scene.camera, width, height)
            else:
                vscene = sync.build(depsgraph, width, height)
                vscene.set_frame_time(max(0, frame_cur), time_cur, 0.0, 0.0)
            vscene.set_transparent_background(transparent)
            self.update_stats("", "Verion: starting the GPU")
            engine = nat.Engine(vscene)
            if not blur_active:
                self._seq_sync = sync
                self._seq_engine = engine
                self._seq_size = (width, height)

        self._seq_frame = frame_cur if not blur_active else None
        try:
            cfg = settings.native_settings(width, height, final=True)
            if scene.render.use_border:
                x0, y0, x1, y1 = self._region(scene, width, height)
                cfg["region"] = [x0, height - y1, x1, height - y0]
            need = [p for p in PASSES if getattr(layer, p[4], False)]
            if need and cfg["mode"] != "stylized":
                cfg["lighting_aovs"] = any(p[3] in {"direct_diffuse", "indirect_diffuse", "emission"} for p in need)
            if transparent and sync.catcher_ids():
                cfg["lighting_aovs"] = True  # the shadow catcher reads the visibility
            if getattr(layer, "lightgroups", ()):
                cfg["lighting_aovs"] = True
            job = engine.start(cfg)
            total = cfg["spp"]
            while not job.wait(0.1):
                if self.test_break():
                    job.cancel()
                done = job.samples()
                self.update_progress(min(done / total, 1.0))
                self.update_stats("", f"Verion: {done}/{total} samples")
                latest = job.latest()
                if latest is not None:
                    self._show(latest[2], layer, scene)
            result = job.result()
        except RuntimeError as e:
            self.report({"ERROR"}, str(e))
            return
        finally:
            if blur_active:
                engine.close()
        self._write(result, layer, scene, width, height, sync, transparent)
        self.update_progress(1.0)

    def _render_shutter_slices(self, nat, depsgraph, scene, settings, layer, width, height, transparent, fps, frame_cur):
        """Physical rigid/deformed/light/camera motion blur via stratified sub-frame steps (ADR-0024)."""
        if self._seq_engine is not None:
            self._seq_engine.close()
            self._seq_engine = None
            self._seq_sync = None
            self._seq_frame = None
        total_spp = max(1, int(settings.samples))
        steps = min(int(settings.shutter_steps), total_spp)
        base_spp, rem_spp = divmod(total_spp, steps)
        shutter = float(settings.shutter)
        need = [p for p in PASSES if getattr(layer, p[4], False)]

        combined_sum = None
        weight_sum = 0.0
        center_result = None
        sync = None
        engine = None
        done_spp = 0
        try:
            for s in range(steps):
                if self.test_break():
                    return None, None
                step_spp = base_spp + (1 if s < rem_spp else 0)
                if step_spp == 0:
                    continue
                u = (s + 0.5) / steps
                f_sub = frame_cur - 0.5 * shutter + u * shutter
                f_int = int(np.floor(f_sub))
                self.frame_set(f_int, subframe=float(f_sub - f_int))
                if sync is None:
                    self.update_stats("", "Verion: building the scene")
                    sync = Sync(nat, self._warn)
                    vscene = sync.build(depsgraph, width, height)
                    vscene.set_transparent_background(transparent)
                    engine = nat.Engine(vscene)
                else:
                    vscene = sync.scene
                    vscene.reset_temporal_history()
                    vscene.set_frame_time(max(0, f_int), f_sub / fps, 0.0, 0.0)
                    if not sync.update(depsgraph):
                        engine.close()
                        sync = Sync(nat, self._warn)
                        vscene = sync.build(depsgraph, width, height)
                        vscene.set_transparent_background(transparent)
                        engine = nat.Engine(vscene)
                    else:
                        sync.set_camera(depsgraph, scene.camera, width, height)
                cfg = settings.native_settings(width, height, final=True)
                if scene.render.use_border:
                    x0, y0, x1, y1 = self._region(scene, width, height)
                    cfg["region"] = [x0, height - y1, x1, height - y0]
                cfg["spp"] = step_spp
                if need and cfg["mode"] != "stylized":
                    cfg["lighting_aovs"] = any(p[3] in {"direct_diffuse", "indirect_diffuse", "emission"} for p in need)
                if transparent and sync.catcher_ids():
                    cfg["lighting_aovs"] = True
                job = engine.start(cfg)
                while not job.wait(0.05):
                    if self.test_break():
                        job.cancel()
                    cur = done_spp + job.samples()
                    self.update_progress(min(cur / total_spp, 1.0))
                    self.update_stats("", f"Verion: motion blur {s + 1}/{steps} ({cur}/{total_spp} spp)")
                res = job.result()
                done_spp += step_spp
                c = np.asarray(res["combined"], dtype=np.float32)
                combined_sum = c * step_spp if combined_sum is None else combined_sum + c * step_spp
                weight_sum += step_spp
                if s == steps // 2:
                    center_result = res
        except RuntimeError as e:
            self.report({"ERROR"}, str(e))
            return None, None
        finally:
            self.frame_set(frame_cur, subframe=0.0)
            if engine is not None:
                engine.close()
        if center_result is None or combined_sum is None or weight_sum <= 0.0:
            return None, None
        center_result["combined"] = (combined_sum / weight_sum).astype(np.float32)
        center_result["info"]["samples"] = done_spp
        return center_result, sync

    @staticmethod
    def _region(scene, width, height):
        """(x0, y0, x1, y1) of the render border from the bottom left, or the whole frame."""
        rd = scene.render
        if not rd.use_border:
            return 0, 0, width, height
        x0, y0 = int(rd.border_min_x * width), int(rd.border_min_y * height)
        x1, y1 = max(int(rd.border_max_x * width), x0 + 1), max(int(rd.border_max_y * height), y0 + 1)
        return x0, y0, x1, y1

    def _show(self, rgba, layer, scene):
        """Progress image: the Combined pass only."""
        rd = scene.render
        scale = rd.resolution_percentage / 100.0
        full_w = max(1, int(rd.resolution_x * scale))
        full_h = max(1, int(rd.resolution_y * scale))
        x0, y0, x1, y1 = self._region(scene, full_w, full_h)
        rw, rh = x1 - x0, y1 - y0
        height, width = rgba.shape[:2]
        if (width, height) == (rw, rh):
            crop = rgba
        else:
            crop = rgba[height - y1 : height - y0, x0:x1]
        res = self.begin_result(0, 0, rw, rh, layer=layer.name)
        res.layers[0].passes["Combined"].rect.foreach_set(np.ascontiguousarray(crop[::-1]).ravel())
        self.end_result(res, highlight=True)

    def _write(self, result, layer, scene, width, height, sync=None, transparent=False):
        x0, y0, x1, y1 = self._region(scene, width, height)
        rw, rh = x1 - x0, y1 - y0
        # Blender places the border region itself: tile coordinates start at its corner.
        res = self.begin_result(0, 0, rw, rh, layer=layer.name)
        passes = res.layers[0].passes
        # Row 0 of our arrays is the top of the image; Blender's is the bottom.
        top = height - y1
        crypto = {}
        if sync is not None:
            objects, mats, assets = sync.id_names()
            for kind, flag in cryptomatte.KINDS:
                if f"Crypto{kind}00" in passes:
                    names = {"Object": objects, "Material": mats, "Asset": assets}[kind]
                    ids = result["material_id"] if kind == "Material" else result["object_id"]
                    crypto[f"Crypto{kind}00"] = (4, cryptomatte.layer_pass(ids, names), kind, names)
        arrays = pass_arrays(result, set(passes.keys()), transparent, sync.catcher_ids() if sync else ())
        arrays.update({k: v[:2] for k, v in crypto.items()})
        if "light_groups" in result:
            lgs = list(getattr(layer, "lightgroups", ()))[:8]
            lg_arr = np.asarray(result["light_groups"], dtype=np.float32)
            for i, lg in enumerate(lgs):
                pname = f"Combined_{lg.name}"
                if pname in passes and i < lg_arr.shape[0]:
                    arrays[pname] = (3, lg_arr[i])
        for name, (_n, arr) in arrays.items():
            if arr.shape[0] == rh and arr.shape[1] == rw:
                crop = arr
            else:
                crop = arr[top : top + rh, x0:x1]
            passes[name].rect.foreach_set(np.ascontiguousarray(crop[::-1], dtype=np.float32).ravel())
        self.end_result(res)
        # The stamp fields reach the saved image (EXR header) only when added to the finished result.
        final = self.get_result()
        fields = stamp_fields(scene.verion, result["info"])
        for _name, (_n, _a, kind, names) in crypto.items():
            fields.update(cryptomatte.metadata(layer.name, kind, names))
        for key, value in fields.items():
            compat.stamp_field(final, scene, key, value)


def combined_rgba(result, transparent=False, catchers=()):
    """(H, W, 4) Combined. A transparent film takes alpha from the coverage of the scene (the sky was
    already dropped for camera rays). A shadow catcher shows black with the shadow as alpha: one minus
    the share of direct light that reaches it (the Visibility AOV)."""
    c = result["combined"]
    a = np.ones(c.shape[:2], np.float32)
    if transparent and "coverage" in result:
        a = np.asarray(result["coverage"], np.float32)
        if len(catchers) and "visibility" in result:
            m = np.isin(result["object_id"], np.asarray(list(catchers)) + 1)
            shadow = 1.0 - np.clip(result["visibility"], 0.0, 1.0)
            c = np.where(m[..., None], 0.0, c)
            a = np.where(m, shadow * a, a)
    return np.concatenate([c, a[..., None]], axis=2).astype(np.float32)


def pass_arrays(result, available, transparent=False, catchers=()):
    """{Blender pass name: (channels, array (H, W, channels))} for the passes in `available`."""
    out = {"Combined": (4, combined_rgba(result, transparent, catchers))}
    for name, _chan, n, key, _flag in PASSES:
        if name in available and key in result:
            a = np.asarray(result[key], dtype=np.float32)
            out[name] = (n, a if a.ndim == 3 else a[..., None])
    return {k: v for k, v in out.items() if k in available}


def stamp_fields(settings, info):
    """Metadata stored in the saved image (EXR header): non-physical output is marked (ADR-0008)."""
    f = {
        "Verion Physical": "true" if info["physical"] else "false",
        "Verion Mode": settings.mode.lower(),
        "Verion Samples": str(info["samples"]),
    }
    if settings.adaptive:
        f["Verion Adaptive Threshold"] = str(settings.adaptive_threshold)
    nrc = settings.nrc and settings.mode != "REFERENCE"
    if (settings.restir or settings.mode == "INTERACTIVE") and not nrc:
        f["Verion ReSTIR"] = "di+gi" if settings.restir_gi or settings.mode == "INTERACTIVE" else "di"
    if nrc:
        f["Verion NRC"] = "true"
    if settings.denoise:
        f["Verion Denoiser"] = "oidn"
    if settings.temporal and settings.mode != "REFERENCE" and not (settings.motion_blur and settings.shutter > 0.0):
        f["Verion Temporal"] = "true"
    if settings.motion_blur and settings.shutter > 0.0:
        f["Verion Shutter"] = f"{settings.shutter:.3f} ({settings.shutter_steps} steps)"
    return f


def _upload(image):
    """A float RGBA texture of a viewport frame `(version, samples, (h, w, 4) array)`."""
    if image is None:
        return None
    rgba = np.ascontiguousarray(image[2][::-1], dtype=np.float32)  # texture row 0 is the bottom
    h, w = rgba.shape[:2]
    buf = gpu.types.Buffer("FLOAT", w * h * 4, rgba.ravel())
    return gpu.types.GPUTexture((w, h), format="RGBA32F", data=buf)


def _draw(texture, region):
    """Draws the texture over the region (stretched when rendered at a lower resolution).

    A frame of another aspect (the region was just resized) is fitted, never distorted."""
    shader = gpu.shader.from_builtin("IMAGE")
    coords = ((0, 0), (1, 0), (1, 1), (0, 1))
    batch = batch_for_shader(shader, "TRI_FAN", {"pos": coords, "texCoord": coords})
    w, h = float(region.width), float(region.height)
    if abs((texture.width / texture.height) / (w / h) - 1.0) > 0.02:
        k = min(w / texture.width, h / texture.height)
        sw, sh = texture.width * k, texture.height * k
        ox, oy = (w - sw) / 2, (h - sh) / 2
    else:
        sw, sh, ox, oy = w, h, 0.0, 0.0
    with gpu.matrix.push_pop():
        gpu.matrix.translate((ox, oy))
        gpu.matrix.scale((sw, sh))
        shader.bind()
        shader.uniform_sampler("image", texture)
        batch.draw(shader)
