"""Viewport render (IPR): one interactive native job that follows the depsgraph (REQ-DCC-002).

The logic is kept apart from `RenderEngine` so it can be driven without a 3D view: a view is
described by its camera-to-world matrix and its projection (`View`), which the engine reads from
`context.region_data`.
"""
import math
import time

import numpy as np

from . import camera, convert
from .sync import Sync

# How far a perspective camera stands back to stand in for an orthographic view, in view extents.
ORTHO_DISTANCE = 2000.0
# While the camera moves the job renders at this fraction of the size; it returns to full size
# after the view has been still for SETTLE_S seconds.
MOVE_SCALE = 0.25
SETTLE_S = 0.3


class View:
    """A 3D view: camera-to-world (Blender, 4x4), the window (projection) matrix and the region size."""

    def __init__(
        self,
        camera_to_world,
        window,
        width,
        height,
        focus_distance=10.0,
        aperture_radius=0.0,
        aperture_blades=0,
        aperture_rotation=0.0,
        clip_near=0.0,
        clip_far=0.0,
    ):
        self.camera_to_world = np.array(camera_to_world, dtype=np.float64)
        self.window = np.array(window, dtype=np.float64)
        self.width, self.height = int(width), int(height)
        self.focus_distance = float(focus_distance)
        self.aperture_radius = float(aperture_radius)
        self.aperture_blades = int(aperture_blades)
        self.aperture_rotation = float(aperture_rotation)
        self.clip_near = float(clip_near)
        self.clip_far = float(clip_far)

    @classmethod
    def from_region(cls, region_data, region, scene=None):
        focus, radius, blades, rotation = 10.0, 0.0, 0, 0.0
        clip_near, clip_far = 0.0, 0.0
        if (
            scene is not None
            and getattr(region_data, "view_perspective", None) == "CAMERA"
            and scene.camera is not None
        ):
            focus, radius, blades, rotation = camera.dof_params(scene.camera)
            clip_near = max(float(scene.camera.data.clip_start), 0.0)
            clip_far = max(float(scene.camera.data.clip_end), 0.0)
        return cls(
            region_data.view_matrix.inverted(),
            region_data.window_matrix,
            region.width,
            region.height,
            focus,
            radius,
            blades,
            rotation,
            clip_near,
            clip_far,
        )

    @property
    def orthographic(self):
        return abs(self.window[3][3] - 1.0) < 1e-6 and abs(self.window[3][2]) < 1e-6

    def camera(self):
        """(camera-to-world 3x4 in Verion space, vertical fov, shift, orthographic, ortho_scale)."""
        m = self.camera_to_world.copy()
        p = self.window
        if self.orthographic:
            # Exact native orthographic projection: P[1][1] = 2 / ortho_height, P[0][3] = -shift_x, P[1][3] = -shift_y.
            ortho_scale = max(2.0 / abs(float(p[1][1])), 1e-4)
            shift = (-float(p[0][3]), -float(p[1][3]))
            return convert.matrix(m), 0.8, shift, True, ortho_scale
        fov = 2.0 * math.atan(1.0 / float(p[1][1]))
        shift = (float(p[0][2]), float(p[1][2]))
        return convert.matrix(m), fov, shift, False, 4.0


def settings_key(settings):
    """What restarts the job when it changes."""
    return tuple(
        tuple(v) if hasattr(v, "__len__") and not isinstance(v, str) else v
        for v in (
            getattr(settings, k) for k in (
                "mode", "viewport_engine", "aerion_gi", "aerion_gi_algorithm",
                "aerion_rc_adaptive_probes", "aerion_rc_world_radiance_cache",
                "aerion_rc_importance_sampling", "aerion_rc_probe_rough_specular",
                "aerion_rc_restir_di", "aerion_screen_space_trace",
                "aerion_specular_reflections", "aerion_hash_cache", "aerion_cell_size",
                "aerion_max_radiance", "aerion_cache_decay", "aerion_ao", "aerion_ao_radius",
                "aerion_ao_strength", "aerion_temporal", "aerion_jitter", "aerion_max_history",
                "aerion_render_scale", "aerion_atrous_iterations", "aerion_settle_frames",
                "aerion_anti_aliasing", "aerion_gpu_culling", "aerion_hiz_culling",
                "aerion_area_light_samples", "viewport_samples", "viewport_restir", "integrator",
                "multiscatter", "restir", "restir_gi", "restir_candidates", "restir_history",
                "nrc", "clean_samples", "viewport_scale", "viewport_denoise", "denoise_device",
                "denoise_stage", "temporal", "temporal_alpha",
                "post_exposure", "post_contrast", "post_saturation", "post_white_balance",
                "post_bloom", "post_bloom_threshold", "post_bloom_radius",
                "post_chromatic_aberration", "post_vignette", "post_vignette_smoothness",
                "post_grain", "post_sharpen",
            )
        )
    )


class Viewport:
    def __init__(self, native, report=None):
        self.native = native
        self.report = report or (lambda level, msg: print(f"{level}: {msg}"))
        self.sync = None
        self.engine = None
        self.job = None
        self.key = None
        self.size = None        # the full render size; the job renders smaller while the camera moves
        self.moving = False
        self.last_move = 0.0
        self.last_edit = 0.0
        self.active_engine = "verion"
        self.handed_off = False
        self.view = None
        self.image = None       # latest (version, samples, rgba array)
        self.stats = {}
        self.failed = False
        self.error = None
        self.last_frame = None

    def _can_aerion(self):
        fn = getattr(self.native, "aerion_available", None)
        return bool(fn()) if callable(fn) else False

    def _initial_engine(self, settings):
        ve = getattr(settings, "viewport_engine", "VERION")
        if ve in ("AUTO", "AERION") and self._can_aerion():
            return "aerion"
        return "verion"

    def awaiting_handoff(self, settings):
        return (
            getattr(settings, "viewport_engine", "VERION") == "AUTO"
            and self._can_aerion()
            and self.active_engine == "aerion"
            and not self.handed_off
        )

    # -- lifecycle --------------------------------------------------------------------------------

    def close(self):
        if self.job is not None:
            self.job.cancel()
        if self.engine is not None:
            self.engine.close()
        self.job = self.engine = self.sync = None

    def _render_size(self, settings, view):
        s = float(settings.viewport_scale)
        return max(1, int(view.width * s)), max(1, int(view.height * s))

    def _build(self, depsgraph, view, settings):
        self.close()
        self.sync = Sync(self.native, self.report)
        w, h = self._render_size(settings, view)
        scene = self.sync.build(depsgraph, w, h, with_camera=False)
        bscene = depsgraph.scene
        fps = max(1.0, bscene.render.fps / max(bscene.render.fps_base, 1e-6))
        f = int(bscene.frame_current)
        scene.set_frame_time(max(0, f), f / fps, 0.0, 0.0)
        self.last_frame = f
        self._apply_view(view)
        self.engine = self.native.Engine(scene)
        self.last_edit = time.monotonic()
        self.handed_off = False
        self._start(settings, w, h, engine=self._initial_engine(settings))

    def _start(self, settings, w, h, scale=1.0, engine=None):
        eng = engine or self._initial_engine(settings)
        cfg = settings.native_settings(
            max(1, int(w * scale)), max(1, int(h * scale)), final=False, engine_override=eng
        )
        self.job = self.engine.start(cfg, interactive=True)  # replaces a running job
        self.active_engine = eng
        self.failed = False
        self.error = None
        self.key = settings_key(settings)
        self.size = (w, h)
        self.moving = scale < 1.0

    def _apply_view(self, view):
        t, fov, shift, is_ortho, ortho_scale = view.camera()
        self.sync.scene.set_camera(
            t,
            fov,
            view.focus_distance,
            view.aperture_radius,
            shift,
            orthographic=is_ortho,
            ortho_scale=ortho_scale,
            clip_near=view.clip_near,
            clip_far=view.clip_far,
            aperture_blades=view.aperture_blades,
            aperture_rotation=view.aperture_rotation,
        )
        self.view = view

    # -- the engine's callbacks --------------------------------------------------------------------

    def update(self, depsgraph, view, settings):
        """`view_update`: follows the depsgraph and the view. Returns True when the image will change."""
        w, h = self._render_size(settings, view)
        if self.engine is None:
            self._build(depsgraph, view, settings)
            return True
        settings_or_size_changed = self.key != settings_key(settings) or self.size != (w, h)
        bscene = depsgraph.scene
        fps = max(1.0, bscene.render.fps / max(bscene.render.fps_base, 1e-6))
        f = int(bscene.frame_current)
        if self.last_frame is not None and f != self.last_frame:
            if f == self.last_frame + 1:
                self.sync.scene.advance_frame(max(0, f), f / fps, 0.0, 0.0)
            else:
                self.sync.scene.reset_temporal_history()
                self.sync.scene.set_frame_time(max(0, f), f / fps, 0.0, 0.0)
            self.last_frame = f
        if not self.sync.update(depsgraph):
            self._build(depsgraph, view, settings)  # the structure changed: rebuild (no removal in the IR)
            return True
        self._apply_view(view)
        self.last_edit = time.monotonic()
        if settings_or_size_changed:
            self.handed_off = False
            self._start(settings, w, h, engine=self._initial_engine(settings))
        elif getattr(settings, "viewport_engine", "VERION") == "AUTO" and self._can_aerion():
            self.handed_off = False
            if self.active_engine != "aerion":
                self._start(settings, *self.size, engine="aerion")
        return True

    def set_view(self, view, settings):
        """`view_draw` saw the user move the view: only the camera changes."""
        if self.engine is not None and self._view_changed(view):
            self._apply_view(view)
            now = time.monotonic()
            self.last_move = now
            self.last_edit = now
            ve = getattr(settings, "viewport_engine", "VERION")
            if ve == "AUTO" and self._can_aerion():
                self.handed_off = False
                if self.active_engine != "aerion":
                    self._start(settings, *self.size, engine="aerion")
            elif ve == "AERION" and self._can_aerion():
                pass  # Aerion stays real-time at full viewport resolution
            elif settings.viewport_fast_move and not self.moving:
                self._start(settings, *self.size, scale=MOVE_SCALE, engine="verion")

    def settle(self, settings):
        """True when the view has been still long enough: hands off Aerion->Verion (Auto) or full size."""
        now = time.monotonic()
        if self.awaiting_handoff(settings):
            delay = float(getattr(settings, "aerion_handoff_delay", 1.0))
            if now - self.last_edit >= delay:
                self.handed_off = True
                self._start(settings, *self.size, engine="verion")
                return True
        if self.moving and now - self.last_move > SETTLE_S:
            self._start(settings, *self.size, engine="verion")
            return True
        return False

    def resized(self, view, settings):
        """True when the region no longer matches the size the job renders at."""
        return self.size is not None and self.size != self._render_size(settings, view)

    def _view_changed(self, view):
        v = self.view
        return v is None or not (
            np.allclose(v.camera_to_world, view.camera_to_world)
            and np.allclose(v.window, view.window)
            and abs(v.focus_distance - view.focus_distance) <= 1e-6
            and abs(v.aperture_radius - view.aperture_radius) <= 1e-6
        )

    def poll(self):
        """The newest unread frame `(version, samples, (h, w, 4) array)`, or None."""
        if self.job is None:
            return None
        got = self.job.latest()
        if got is not None:
            self.image = got
        self.stats = self.job.stats()
        if self.job.done() and not self.failed:  # an interactive job only ends on an error
            self.failed = True
            try:
                self.job.result()
            except RuntimeError as e:
                self.error = str(e)
                self.report("ERROR", f"Verion: the viewport job stopped: {e}")
        return got

    def status(self):
        if self.error is not None:
            return f"Error: {self.error}"
        if self.job is None:
            return ""
        s = self.job.samples()
        if self.active_engine == "aerion":
            gpu_ms = self.stats.get("gpu_ms")
            if gpu_ms is not None and gpu_ms > 0.0:
                fps = 1000.0 / gpu_ms
                return f"Aerion {fps:.0f} fps ({gpu_ms:.1f} ms) | frame {s}"
            return f"Aerion frame {s}"
        clean = self.stats.get("clean_s")
        text = f"Verion {s} spp"
        if clean is not None:
            text += f" | clean preview {clean:.2f} s"
        return text
