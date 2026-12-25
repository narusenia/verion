import bpy

from . import compat, native


class VerionPanel:
    bl_space_type = "PROPERTIES"
    bl_region_type = "WINDOW"
    bl_context = "render"
    COMPAT_ENGINES = {"VERION"}

    @classmethod
    def poll(cls, context):
        return context.engine in cls.COMPAT_ENGINES


class VERION_PT_status(VerionPanel, bpy.types.Panel):
    bl_label = "Verion"

    @classmethod
    def poll(cls, context):
        return context.engine in cls.COMPAT_ENGINES and not native.available()[0]

    def draw(self, context):
        self.layout.alert = True
        self.layout.label(text="Native extension unavailable", icon="ERROR")
        self.layout.label(text=native.available()[1])


class VERION_PT_mode(VerionPanel, bpy.types.Panel):
    bl_label = "Mode"

    def draw(self, context):
        s = context.scene.verion
        col = self.layout.column()
        col.prop(s, "mode", expand=True)
        if s.mode != "REFERENCE":
            col.label(text="Output is marked non-physical", icon="INFO")


class VERION_PT_sampling(VerionPanel, bpy.types.Panel):
    bl_label = "Sampling"

    def draw(self, context):
        s = context.scene.verion
        col = self.layout.column()
        col.prop(s, "samples")
        col.prop(s, "integrator")
        col.prop(s, "multiscatter")
        col.prop(s, "max_depth")
        col.prop(s, "rr_start_depth")
        if s.mode != "REFERENCE":
            col.prop(s, "indirect_clamp")
        col.prop(s, "bake_size")


class VERION_PT_viewport(VerionPanel, bpy.types.Panel):
    bl_label = "Viewport"
    bl_parent_id = "VERION_PT_sampling"

    def draw(self, context):
        s = context.scene.verion
        col = self.layout.column()
        col.prop(s, "viewport_engine")
        if s.viewport_engine == "AUTO":
            col.prop(s, "aerion_handoff_delay")
        if s.viewport_engine in {"AUTO", "AERION"}:
            box = col.box()
            box.label(text="Aerion Real-Time GI")
            box.prop(s, "aerion_gi")
            if s.aerion_gi:
                box.prop(s, "aerion_gi_algorithm")
                if s.aerion_gi_algorithm == "radiance_cache":
                    box.prop(s, "aerion_rc_adaptive_probes")
                    box.prop(s, "aerion_rc_world_radiance_cache")
                    box.prop(s, "aerion_rc_importance_sampling")
                    box.prop(s, "aerion_rc_probe_rough_specular")
                    box.prop(s, "aerion_rc_restir_di")
                box.prop(s, "aerion_screen_space_trace")
                box.prop(s, "aerion_specular_reflections")
                box.prop(s, "aerion_hash_cache")
                if s.aerion_hash_cache:
                    box.prop(s, "aerion_cell_size")
                    box.prop(s, "aerion_max_radiance")
                    box.prop(s, "aerion_cache_decay")
                box.prop(s, "aerion_ao")
                if s.aerion_ao:
                    box.prop(s, "aerion_ao_radius")
                    box.prop(s, "aerion_ao_strength")
            box.prop(s, "aerion_temporal")
            box.prop(s, "aerion_render_scale")
            if s.aerion_temporal:
                box.prop(s, "aerion_jitter")
                box.prop(s, "aerion_max_history")
                box.prop(s, "aerion_atrous_iterations")
            box.prop(s, "aerion_settle_frames")
            box.prop(s, "aerion_anti_aliasing")
            box.prop(s, "aerion_area_light_samples")
            box.prop(s, "aerion_gpu_culling")
            if s.aerion_gpu_culling:
                box.prop(s, "aerion_hiz_culling")
        col.separator()
        col.prop(s, "viewport_samples")
        col.prop(s, "viewport_scale")
        col.prop(s, "viewport_fast_move")
        col.prop(s, "viewport_restir")
        col.prop(s, "clean_samples")


class VERION_PT_adaptive(VerionPanel, bpy.types.Panel):
    bl_label = "Adaptive Sampling"
    bl_parent_id = "VERION_PT_sampling"
    bl_options = {"DEFAULT_CLOSED"}

    def draw_header(self, context):
        self.layout.prop(context.scene.verion, "adaptive", text="")

    def draw(self, context):
        s = context.scene.verion
        col = self.layout.column()
        col.active = s.adaptive
        col.prop(s, "adaptive_threshold")
        col.prop(s, "adaptive_min_samples")


class VERION_PT_restir(VerionPanel, bpy.types.Panel):
    bl_label = "ReSTIR"
    bl_parent_id = "VERION_PT_sampling"
    bl_options = {"DEFAULT_CLOSED"}

    def draw_header(self, context):
        self.layout.prop(context.scene.verion, "restir", text="")

    def draw(self, context):
        s = context.scene.verion
        col = self.layout.column()
        col.active = s.restir
        col.prop(s, "restir_gi")
        col.prop(s, "restir_candidates")
        col.prop(s, "restir_history")
        col.prop(s, "restir_spatial_radius")
        col.prop(s, "restir_spatial_samples")


class VERION_PT_nrc(VerionPanel, bpy.types.Panel):
    bl_label = "Neural Radiance Cache"
    bl_parent_id = "VERION_PT_sampling"
    bl_options = {"DEFAULT_CLOSED"}

    def draw_header(self, context):
        self.layout.prop(context.scene.verion, "nrc", text="")

    def draw(self, context):
        s = context.scene.verion
        col = self.layout.column()
        col.active = s.nrc
        col.label(text="Learns indirect light; replaces ReSTIR. Not physical.")
        col.prop(s, "nrc_batch")
        col.prop(s, "nrc_warmup")
        col.prop(s, "nrc_trust")


class VERION_PT_denoise(VerionPanel, bpy.types.Panel):
    bl_label = "Denoise"
    bl_options = {"DEFAULT_CLOSED"}

    def draw_header(self, context):
        self.layout.prop(context.scene.verion, "denoise", text="")

    def draw(self, context):
        s = context.scene.verion
        col = self.layout.column()
        col.prop(s, "viewport_denoise")
        col = col.column()
        col.active = s.denoise or s.viewport_denoise
        col.prop(s, "denoise_device")
        if s.mode == "STYLIZED":
            col.prop(s, "denoise_stage")


class VERION_PT_temporal(VerionPanel, bpy.types.Panel):
    bl_label = "Temporal Reprojection"
    bl_options = {"DEFAULT_CLOSED"}

    def draw_header(self, context):
        self.layout.prop(context.scene.verion, "temporal", text="")

    def draw(self, context):
        s = context.scene.verion
        col = self.layout.column()
        col.active = s.temporal and s.mode != "REFERENCE" and not (s.motion_blur and s.shutter > 0.0)
        col.prop(s, "temporal_alpha")
        col.prop(s, "temporal_depth_threshold")
        col.prop(s, "temporal_normal_threshold")
        col.prop(s, "temporal_clamp_gamma")


class VERION_PT_motion_blur(VerionPanel, bpy.types.Panel):
    bl_label = "Motion Blur"
    bl_options = {"DEFAULT_CLOSED"}

    def draw_header(self, context):
        self.layout.prop(context.scene.verion, "motion_blur", text="")

    def draw(self, context):
        s = context.scene.verion
        col = self.layout.column()
        col.active = s.motion_blur
        col.prop(s, "shutter")
        col.prop(s, "shutter_steps")
        if s.motion_blur and (s.restir or s.temporal or s.mode == "INTERACTIVE"):
            col.label(text="ReSTIR & Temporal fall back under Motion Blur", icon="INFO")


class VERION_PT_postprocess(VerionPanel, bpy.types.Panel):
    bl_label = "Post Process"
    bl_options = {"DEFAULT_CLOSED"}

    def draw(self, context):
        s = context.scene.verion
        col = self.layout.column()
        col.active = s.mode == "STYLIZED" or s.viewport_engine in {"AUTO", "AERION"}
        if s.mode == "REFERENCE":
            col.label(text="Reference final stays physical (applies to Aerion/Stylized)", icon="INFO")
        col.prop(s, "post_exposure")
        col.prop(s, "post_contrast")
        col.prop(s, "post_saturation")
        col.prop(s, "post_white_balance")
        col.separator()
        col.prop(s, "post_bloom")
        if s.post_bloom > 0.0:
            col.prop(s, "post_bloom_threshold")
            col.prop(s, "post_bloom_radius")
        col.prop(s, "post_chromatic_aberration")
        col.prop(s, "post_vignette")
        if s.post_vignette > 0.0:
            col.prop(s, "post_vignette_smoothness")
        col.prop(s, "post_grain")
        col.prop(s, "post_sharpen")
        col.separator()
        col.prop(s, "post_lut_path")
        if s.post_lut_path:
            col.prop(s, "post_lut_strength")
            col.prop(s, "post_lut_log")


classes = (
    VERION_PT_status,
    VERION_PT_mode,
    VERION_PT_sampling,
    VERION_PT_viewport,
    VERION_PT_adaptive,
    VERION_PT_restir,
    VERION_PT_nrc,
    VERION_PT_denoise,
    VERION_PT_temporal,
    VERION_PT_motion_blur,
    VERION_PT_postprocess,
)


def register():
    for c in classes:
        bpy.utils.register_class(c)
    for p in compat.panels_to_enable():
        p.COMPAT_ENGINES.add("VERION")


def unregister():
    for p in compat.panels_to_enable():
        p.COMPAT_ENGINES.discard("VERION")
    for c in reversed(classes):
        bpy.utils.unregister_class(c)
