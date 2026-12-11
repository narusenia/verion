import bpy
from bpy.props import BoolProperty, EnumProperty, FloatProperty, IntProperty, PointerProperty

MODES = [
    ("REFERENCE", "Reference", "Physical path tracing only; no approximation or stylization"),
    ("INTERACTIVE", "Interactive", "ReSTIR for a faster clean image (not physical)"),
    ("STYLIZED", "Stylized", "Stylization Pass on the first hit (not physical)"),
]

VIEWPORT_ENGINES = [
    (
        "AUTO",
        "Auto (Aerion -> Verion)",
        "Use Aerion real-time GI while navigating or editing, then automatically refine with Verion Path Tracer when still",
    ),
    ("AERION", "Aerion (Real-Time GI)", "Stay in Aerion real-time Hybrid GI in the viewport"),
    ("VERION", "Verion (Path Tracer)", "Always use Verion Path Tracer in the viewport"),
]


class VerionSceneSettings(bpy.types.PropertyGroup):
    mode: EnumProperty(name="Mode", items=MODES, default="REFERENCE")
    viewport_engine: EnumProperty(
        name="Viewport Engine",
        items=VIEWPORT_ENGINES,
        default="AUTO",
    )
    aerion_handoff_delay: FloatProperty(
        name="Verion Handoff Delay",
        description="Seconds of stillness in Auto mode before refining with Verion Path Tracer",
        default=1.0,
        min=0.05,
        max=10.0,
    )
    aerion_gi: BoolProperty(
        name="Hybrid Dynamic GI",
        description="Screen-Space Trace + Hardware RayQuery + Spatial Hash Grid multi-bounce GI",
        default=True,
    )
    aerion_ao: BoolProperty(
        name="Micro-Crevice GTAO",
        description="Short-range Ground-Truth Ambient Occlusion + multi-bounce AO on Aerion GI",
        default=True,
    )
    aerion_ao_strength: FloatProperty(
        name="AO Strength",
        description="Darkening intensity of Aerion short-range GTAO",
        default=0.85,
        min=0.0,
        max=2.0,
    )
    aerion_temporal: BoolProperty(
        name="SVGF Stabilizer",
        description="Motion-vector temporal reprojection + edge-avoiding A-Trous on Aerion lighting",
        default=True,
    )
    aerion_render_scale: FloatProperty(
        name="Aerion Lighting Scale",
        description="Internal lighting scale before native-resolution upsampling and stylization",
        default=0.67,
        min=0.5,
        max=1.0,
    )
    aerion_atrous_iterations: IntProperty(
        name="A-Trous Passes",
        description="Edge-avoiding A-Trous wavelet iterations in Aerion SVGF",
        default=2,
        min=0,
        max=3,
    )
    samples: IntProperty(name="Samples", description="Samples per pixel of a final render", default=64, min=1, soft_max=4096)
    viewport_samples: IntProperty(name="Viewport Samples", default=256, min=1, soft_max=4096)
    viewport_scale: EnumProperty(
        name="Viewport Resolution",
        items=[("1.0", "100%", ""), ("0.5", "50%", ""), ("0.25", "25%", "")],
        default="1.0",
    )
    viewport_fast_move: BoolProperty(
        name="Low Resolution While Moving",
        description="Render the viewport at a quarter of the resolution while the camera moves, then at full resolution",
        default=True,
    )
    clean_samples: IntProperty(
        name="Clean Preview Samples",
        description="Samples after which a viewport frame counts as a clean preview (reported in the status bar)",
        default=16, min=1,
    )
    viewport_restir: BoolProperty(
        name="Viewport ReSTIR",
        description="In Reference mode the viewport uses Interactive (ReSTIR); turn off for a physical viewport",
        default=True,
    )
    bake_size: EnumProperty(
        name="Bake Size",
        description="Texture size for procedural material inputs, which are baked with Cycles",
        items=[("512", "512", ""), ("1024", "1024", ""), ("2048", "2048", ""), ("4096", "4096", "")],
        default="1024",
    )
    integrator: EnumProperty(
        name="Integrator",
        items=[("MEGAKERNEL", "Megakernel", "One thread per path"), ("WAVEFRONT", "Wavefront", "One kernel per stage")],
        default="MEGAKERNEL",
    )
    multiscatter: BoolProperty(name="Multiple Scattering", description="Energy compensation for rough GGX", default=True)
    max_depth: IntProperty(name="Max Bounces", description="Maximum path bounce depth", default=8, min=1, max=32)
    rr_start_depth: IntProperty(name="RR Start Depth", description="Bounce depth where Russian roulette begins", default=2, min=0, max=32)
    indirect_clamp: FloatProperty(name="Indirect Clamp", description="Clamp indirect radiance to suppress fireflies (0 = off; non-physical)", default=0.0, min=0.0, soft_max=50.0)

    adaptive: BoolProperty(name="Adaptive Sampling", description="Stop converged pixels early (not physical)", default=False)
    adaptive_threshold: FloatProperty(name="Noise Threshold", default=0.02, min=0.0, precision=4)
    adaptive_min_samples: IntProperty(name="Min Samples", default=16, min=1)

    restir: BoolProperty(name="ReSTIR", description="ReSTIR DI/GI in Stylized mode (not physical)", default=False)
    restir_gi: BoolProperty(name="ReSTIR GI", default=True)
    restir_candidates: IntProperty(name="Candidates", default=4, min=1)
    restir_history: IntProperty(name="History", default=4, min=1)
    restir_spatial_radius: IntProperty(name="Spatial Radius", description="Spatial reuse search radius in pixels", default=6, min=0, max=32)
    restir_spatial_samples: IntProperty(name="Spatial Samples", description="Number of spatial neighbours resampled per frame", default=2, min=0, max=8)
    nrc: BoolProperty(
        name="Neural Radiance Cache",
        description="Learn the indirect light while rendering; replaces ReSTIR, Metal only (not physical)",
        default=False,
    )
    nrc_batch: IntProperty(name="NRC Batch", default=16384, min=256, max=65536)
    nrc_warmup: IntProperty(name="NRC Warmup Steps", default=128, min=0, max=512)
    nrc_trust: FloatProperty(name="NRC Trust", default=0.5, min=0.05, soft_max=2.0)

    denoise: BoolProperty(name="Denoise", description="Intel Open Image Denoise (not physical)", default=False)
    viewport_denoise: BoolProperty(
        name="Viewport Denoise",
        description="Denoise the viewport image with Open Image Denoise (not physical). Uses the device chosen below",
        default=False,
    )
    denoise_device: EnumProperty(
        name="Device",
        items=[
            ("CPU", "CPU", ""),
            ("METAL", "Metal", "Apple GPU, through the OIDN module that ships with Blender"),
            ("CUDA", "CUDA", "NVIDIA GPU, through the OIDN module that ships with Blender"),
            ("HIP", "HIP", "AMD GPU, through the OIDN module that ships with Blender"),
        ],
        default="CPU",
    )
    denoise_stage: EnumProperty(
        name="Stylized Stage",
        items=[("INPUT", "Input", "Denoise the lighting before the Toon bands are cut"), ("OUTPUT", "Output", "Denoise the stylized image")],
        default="INPUT",
    )
    temporal: BoolProperty(name="Temporal Reprojection", description="EMA history reprojection across frames (not physical)", default=False)
    temporal_alpha: FloatProperty(name="Blend Alpha", default=0.2, min=0.01, max=1.0)
    temporal_depth_threshold: FloatProperty(name="Depth Threshold", default=0.05, min=0.0, max=1.0)
    temporal_normal_threshold: FloatProperty(name="Normal Threshold", default=0.9, min=-1.0, max=1.0)
    temporal_clamp_gamma: FloatProperty(name="Clamp Gamma", default=1.5, min=0.0, soft_max=5.0)

    motion_blur: BoolProperty(
        name="Motion Blur",
        description="Physical motion blur across the shutter interval (works in Reference mode; ReSTIR/Temporal fall back)",
        default=False,
    )
    shutter: FloatProperty(
        name="Shutter",
        description="Shutter duration as a fraction of one frame interval",
        default=0.5, min=0.0, max=1.0,
    )
    shutter_steps: IntProperty(
        name="Shutter Steps",
        description="Stratified sub-frame steps for rigid, deformed and light motion blur (1 = camera blur only)",
        default=8, min=1, max=32,
    )

    post_exposure: FloatProperty(name="Grade EV", default=0.0, min=-4.0, max=4.0)
    post_contrast: FloatProperty(name="Contrast", default=1.0, min=0.25, max=2.5)
    post_saturation: FloatProperty(name="Saturation", default=1.0, min=0.0, max=2.0)
    post_bloom: FloatProperty(name="Bloom", default=0.0, min=0.0, soft_max=2.0)
    post_bloom_threshold: FloatProperty(name="Bloom Threshold", default=1.0, min=0.0, soft_max=5.0)
    post_bloom_radius: FloatProperty(name="Bloom Radius", default=4.0, min=0.5, max=16.0)
    post_chromatic_aberration: FloatProperty(name="Chromatic Aberration", default=0.0, min=0.0, soft_max=8.0)
    post_vignette: FloatProperty(name="Vignette", default=0.0, min=0.0, max=1.0)
    post_vignette_smoothness: FloatProperty(name="Vignette Smoothness", default=0.5, min=0.05, max=1.0)
    post_grain: FloatProperty(name="Film Grain", default=0.0, min=0.0, max=0.5)
    post_sharpen: FloatProperty(name="Sharpen", default=0.0, min=0.0, max=1.0)

    def native_settings(self, width, height, final, engine_override=None):
        """The settings dict of `verion.Engine.start`."""
        use_aerion = (not final) and engine_override == "aerion"
        mode = self.mode
        if not final and not use_aerion and mode == "REFERENCE" and self.viewport_restir:
            mode = "INTERACTIVE"
        d = {
            "engine": "aerion" if use_aerion else "verion",
            "mode": mode.lower(),
            "width": width,
            "height": height,
            "spp": self.samples if final else self.viewport_samples,
            "integrator": self.integrator.lower(),
            "multiscatter": self.multiscatter,
            "max_depth": self.max_depth,
            "rr_start_depth": self.rr_start_depth,
            "indirect_clamp": 0.0 if (mode == "REFERENCE" or use_aerion) else self.indirect_clamp,
            "clean_spp": self.clean_samples,
        }
        grade = {
            "exposure": float(self.post_exposure),
            "contrast": float(self.post_contrast),
            "saturation": float(self.post_saturation),
            "bloom_intensity": float(self.post_bloom),
            "bloom_threshold": float(self.post_bloom_threshold),
            "bloom_radius": float(self.post_bloom_radius),
            "chromatic_aberration": float(self.post_chromatic_aberration),
            "vignette_intensity": float(self.post_vignette),
            "vignette_smoothness": float(self.post_vignette_smoothness),
            "grain_intensity": float(self.post_grain),
            "sharpen": float(self.post_sharpen),
        }
        has_grade = (
            self.post_exposure != 0.0
            or self.post_contrast != 1.0
            or self.post_saturation != 1.0
            or self.post_bloom > 0.0
            or self.post_chromatic_aberration > 0.0
            or self.post_vignette > 0.0
            or self.post_grain > 0.0
            or self.post_sharpen > 0.0
        )
        if use_aerion:
            d["aerion"] = {
                "gi": self.aerion_gi,
                "ambient_occlusion": self.aerion_ao,
                "ao_strength": float(self.aerion_ao_strength),
                "temporal": self.aerion_temporal,
                "render_scale": float(self.aerion_render_scale),
                "atrous_iterations": int(self.aerion_atrous_iterations),
                "settle_frames": 36,
            }
            if has_grade:
                d["grade"] = grade
            return d
        if has_grade and mode == "STYLIZED":
            d["grade"] = grade
        blur_active = final and self.motion_blur and self.shutter > 0.0
        if final and self.adaptive:
            d["adaptive"] = {"threshold": self.adaptive_threshold, "min_spp": self.adaptive_min_samples}
        if self.nrc and mode != "REFERENCE" and not blur_active:
            d["nrc"] = {
                "batch": self.nrc_batch,
                "warmup_steps": self.nrc_warmup,
                "trust": self.nrc_trust,
            }
        elif self.restir and mode != "REFERENCE" and not blur_active:
            d["restir"] = {
                "gi": self.restir_gi,
                "candidates": self.restir_candidates,
                "history": self.restir_history,
                "spatial_radius": self.restir_spatial_radius,
                "spatial_samples": self.restir_spatial_samples,
            }
        if blur_active and mode == "INTERACTIVE":
            # M5/M8 acceptance rule: Motion Blur falls back from ReSTIR.
            d["mode"] = "reference"
        if self.denoise if final else self.viewport_denoise:
            d["denoise"] = {"device": self.denoise_device.lower(), "stage": self.denoise_stage.lower()}
        if self.temporal and mode != "REFERENCE" and not blur_active:
            d["temporal"] = {
                "alpha": self.temporal_alpha,
                "depth_threshold": self.temporal_depth_threshold,
                "normal_threshold": self.temporal_normal_threshold,
                "clamp_gamma": self.temporal_clamp_gamma,
            }
        return d


classes = (VerionSceneSettings,)


def register():
    for c in classes:
        bpy.utils.register_class(c)
    bpy.types.Scene.verion = PointerProperty(type=VerionSceneSettings)


def unregister():
    del bpy.types.Scene.verion
    for c in reversed(classes):
        bpy.utils.unregister_class(c)
