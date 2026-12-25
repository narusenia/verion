import bpy
from bpy.props import BoolProperty, EnumProperty, FloatProperty, FloatVectorProperty, IntProperty, PointerProperty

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
    aerion_gi_algorithm: EnumProperty(
        name="GI Algorithm",
        description="Dynamic GI architecture used by Aerion",
        items=[
            ("hash_svgf", "Hash + SVGF (A4)", "Per-pixel diffuse ray + spatial hash cache + SVGF"),
            ("radiance_cache", "Aerion RC (A7)", "Adaptive Screen Probes + World Radiance Cache + SHaRC v2 + ReSTIR-DI"),
        ],
        default="radiance_cache",
    )
    aerion_rc_adaptive_probes: BoolProperty(
        name="Adaptive Edge Probes",
        description="Allocate 8x8 sub-tile probes on geometric depth/normal discontinuities",
        default=True,
    )
    aerion_rc_world_radiance_cache: BoolProperty(
        name="World Radiance Cache",
        description="4-cascade world-space directional radiance cache for Radiance-Cascades far-field merge",
        default=True,
    )
    aerion_rc_importance_sampling: BoolProperty(
        name="Radiance-Guided IS",
        description="Concentrate stratified probe rays onto bright narrow windows and apertures",
        default=True,
    )
    aerion_rc_probe_rough_specular: BoolProperty(
        name="Probe Rough Specular",
        description="Sample filtered Screen Probes via GGX cones for medium-rough reflections",
        default=True,
    )
    aerion_rc_restir_di: BoolProperty(
        name="Many-Light ReSTIR-DI",
        description="O(1) reservoir-based importance sampling for scenes with >8 dynamic lights",
        default=True,
    )
    aerion_screen_space_trace: BoolProperty(
        name="Screen-Space Trace",
        description="Trace near-field GI rays against the depth buffer before hardware ray tracing",
        default=True,
    )
    aerion_specular_reflections: BoolProperty(
        name="Specular Reflections",
        description="Trace glossy indirect reflections via GGX VNDF in Aerion",
        default=True,
    )
    aerion_hash_cache: BoolProperty(
        name="Spatial Hash GI Cache",
        description="World-space spatial hash radiance cache for multi-bounce diffuse GI",
        default=True,
    )
    aerion_cell_size: FloatProperty(
        name="Hash Cell Size",
        description="World-space cell size (meters) of Aerion's spatial hash radiance cache",
        default=0.15,
        min=0.02,
        max=4.0,
    )
    aerion_max_radiance: FloatProperty(
        name="GI Radiance Clamp",
        description="Maximum per-ray GI radiance to prevent fireflies",
        default=32.0,
        min=1.0,
        soft_max=128.0,
    )
    aerion_cache_decay: FloatProperty(
        name="Cache Temporal Decay",
        description="Temporal decay factor of cached radiance in the spatial hash grid",
        default=0.95,
        min=0.5,
        max=0.999,
    )
    aerion_ao: BoolProperty(
        name="Micro-Crevice GTAO",
        description="Short-range Ground-Truth Ambient Occlusion + multi-bounce AO on Aerion GI",
        default=True,
    )
    aerion_ao_radius: FloatProperty(
        name="AO Radius",
        description="World-space search radius (meters) of Aerion GTAO",
        default=0.45,
        min=0.05,
        max=8.0,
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
    aerion_jitter: BoolProperty(
        name="Sub-Pixel Jitter",
        description="Halton sub-pixel camera jitter for temporal super-sampling in Aerion",
        default=False,
    )
    aerion_max_history: IntProperty(
        name="Max History Frames",
        description="Maximum temporal accumulation window for Aerion SVGF",
        default=16,
        min=1,
        max=64,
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
        max=4,
    )
    aerion_settle_frames: IntProperty(
        name="Settle Frames",
        description="Frames Aerion accumulates before going idle when the camera is still",
        default=36,
        min=1,
        max=128,
    )
    aerion_anti_aliasing: BoolProperty(
        name="FXAA Anti-Aliasing",
        description="Post-tonemap FXAA 3.11 edge anti-aliasing in Aerion",
        default=True,
    )
    aerion_gpu_culling: BoolProperty(
        name="GPU Frustum Culling",
        description="Indirect GPU frustum culling for large scenes in Aerion",
        default=True,
    )
    aerion_hiz_culling: BoolProperty(
        name="Hi-Z Occlusion Culling",
        description="Two-phase hierarchical-Z occlusion culling in Aerion",
        default=True,
    )
    aerion_area_light_samples: IntProperty(
        name="Area Light Samples",
        description="Shadow rays per pixel for emissive / area lights in Aerion",
        default=4,
        min=1,
        max=32,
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
        items=[
            ("MEGAKERNEL", "Megakernel", "One thread per path"),
            ("WAVEFRONT", "Wavefront", "One kernel per stage"),
            ("VCM", "Verion RT (VCM)", "Bidirectional VCM + Progressive Photon Merging + Hero Spectral caustics"),
        ],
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
    post_white_balance: FloatVectorProperty(
        name="White Balance",
        description="Linear RGB white-balance multiplier",
        subtype="COLOR",
        size=3,
        default=(1.0, 1.0, 1.0),
        min=0.0,
        soft_max=2.0,
    )
    post_bloom: FloatProperty(name="Bloom", default=0.0, min=0.0, soft_max=2.0)
    post_bloom_threshold: FloatProperty(name="Bloom Threshold", default=1.0, min=0.0, soft_max=5.0)
    post_bloom_radius: FloatProperty(name="Bloom Radius", default=4.0, min=0.5, max=16.0)
    post_chromatic_aberration: FloatProperty(name="Chromatic Aberration", default=0.0, min=0.0, soft_max=8.0)
    post_vignette: FloatProperty(name="Vignette", default=0.0, min=0.0, max=1.0)
    post_vignette_smoothness: FloatProperty(name="Vignette Smoothness", default=0.5, min=0.05, max=1.0)
    post_grain: FloatProperty(name="Film Grain", default=0.0, min=0.0, max=0.5)
    post_sharpen: FloatProperty(name="Sharpen", default=0.0, min=0.0, max=1.0)
    post_lut_path: StringProperty(
        name="3D LUT / OCIO",
        description="Optional Adobe .cube 3D LUT or OpenColorIO .ocio config path (non-physical)",
        default="",
        subtype="FILE_PATH",
    )
    post_lut_strength: FloatProperty(
        name="LUT Strength",
        description="Blend strength of the 3D LUT / OCIO view transform",
        default=1.0, min=0.0, max=1.0,
    )
    post_lut_log: BoolProperty(
        name="ACEScct Log Shaper",
        description="Encode linear HDR through ACEScct before 3D LUT lookup",
        default=False,
    )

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
            "white_balance": [float(c) for c in self.post_white_balance],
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
            or any(abs(c - 1.0) > 1e-6 for c in self.post_white_balance)
            or self.post_bloom > 0.0
            or self.post_chromatic_aberration > 0.0
            or self.post_vignette > 0.0
            or self.post_grain > 0.0
            or self.post_sharpen > 0.0
        )
        lut_path = bpy.path.abspath(self.post_lut_path).strip() if self.post_lut_path else ""
        has_lut = bool(lut_path) and self.post_lut_strength > 0.0
        if use_aerion:
            d["aerion"] = {
                "gi": self.aerion_gi,
                "gi_algorithm": self.aerion_gi_algorithm,
                "rc_adaptive_probes": self.aerion_rc_adaptive_probes,
                "rc_world_radiance_cache": self.aerion_rc_world_radiance_cache,
                "rc_importance_sampling": self.aerion_rc_importance_sampling,
                "rc_probe_rough_specular": self.aerion_rc_probe_rough_specular,
                "rc_restir_di": self.aerion_rc_restir_di,
                "screen_space_trace": self.aerion_screen_space_trace,
                "specular_reflections": self.aerion_specular_reflections,
                "hash_cache": self.aerion_hash_cache,
                "cell_size": float(self.aerion_cell_size),
                "max_radiance": float(self.aerion_max_radiance),
                "cache_decay": float(self.aerion_cache_decay),
                "ambient_occlusion": self.aerion_ao,
                "ao_radius": float(self.aerion_ao_radius),
                "ao_strength": float(self.aerion_ao_strength),
                "temporal": self.aerion_temporal,
                "jitter": self.aerion_jitter,
                "max_history": int(self.aerion_max_history),
                "render_scale": float(self.aerion_render_scale),
                "atrous_iterations": int(self.aerion_atrous_iterations),
                "settle_frames": int(self.aerion_settle_frames),
                "anti_aliasing": self.aerion_anti_aliasing,
                "gpu_culling": self.aerion_gpu_culling,
                "hiz_culling": self.aerion_hiz_culling,
                "area_light_samples": int(self.aerion_area_light_samples),
            }
            if has_grade:
                d["grade"] = grade
            if has_lut:
                d["lut"] = {
                    "path": lut_path,
                    "strength": float(self.post_lut_strength),
                    "log_shaper": bool(self.post_lut_log),
                }
            return d
        if has_grade and mode == "STYLIZED":
            d["grade"] = grade
        if has_lut and mode != "REFERENCE":
            d["lut"] = {
                "path": lut_path,
                "strength": float(self.post_lut_strength),
                "log_shaper": bool(self.post_lut_log),
            }
        blur_active = final and self.motion_blur and self.shutter > 0.0
        if blur_active:
            d["motion_steps"] = int(self.shutter_steps)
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
