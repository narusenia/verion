#!/usr/bin/env python3
"""Renders a multi-scene, 1:1 Verion vs Blender Cycles (Metal GPU) comparison video with
animated vertical wipe, machine specs, render settings, and exact GPU render timings.

Usage:
  python3 scripts/make_cycles_comparison.py [--spp 2048] [--width 1280] [--height 720] \
      [--out renders/verion_vs_cycles_2048spp.mp4] [--force]
"""
import argparse
import json
import math
import os
import re
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

SCENES = [
    {
        "id": "diamond",
        "title": "Diamond Showcase — 57-Facet Tolkowsky TIR & Spectral Fire",
        "scene": "scenes/diamond_showcase.gltf",
        "hdri": None,
        "verion_integrator": "vcm",
        "verion_label": "Verion RT (VCM + Hero Spectral)",
        "cycles_label": "Blender 4.5 Cycles (Path Tracing)",
        "max_depth": 12,
        "indirect_clamp": 0.0,
        "settings_note": "Dispersion + TIR Caustics",
    },
    {
        "id": "caustics",
        "title": "Optical Caustics Lab — Ring Cardioid, Prism Rainbow, SDS Pool, Thin-Film",
        "scene": "scenes/caustics_showcase.gltf",
        "hdri": None,
        "verion_integrator": "vcm",
        "verion_label": "Verion RT (VCM + Dual-APPM SDS)",
        "cycles_label": "Blender 4.5 Cycles (Path Tracing)",
        "max_depth": 10,
        "indirect_clamp": 0.0,
        "settings_note": "SDS Pool + Prism + Ring Caustics",
    },
    {
        "id": "chess",
        "title": "A Beautiful Game — PBR Clearcoat, Marble & Beer-Lambert Volume Glass",
        "scene": "scenes/external/ABeautifulGame/ABeautifulGame.gltf",
        "hdri": "assets/hdri/real/studio_small_08.hdr",
        "verion_integrator": "wavefront",
        "verion_label": "Verion PT (Wavefront Metal)",
        "cycles_label": "Blender 4.5 Cycles (Metal GPU)",
        "max_depth": 10,
        "indirect_clamp": 0.0,
        "settings_note": "KHR_materials_volume + Studio HDRI",
    },
    {
        "id": "sponza",
        "title": "Sponza Palace Atrium — 262k Triangles Multi-Bounce Architectural GI",
        "scene": "scenes/external/Sponza/Sponza.gltf",
        "hdri": "assets/hdri/real/kloofendal_48d_partly_cloudy_puresky.hdr",
        "verion_integrator": "wavefront",
        "verion_label": "Verion PT (Wavefront Metal)",
        "cycles_label": "Blender 4.5 Cycles (Metal GPU)",
        "max_depth": 8,
        "indirect_clamp": 0.0,
        "settings_note": "262k Tris + Sun + Sky HDRI",
    },
    {
        "id": "classroom",
        "title": "Blender Official Classroom — 434 Objects Sunlit Interior GI",
        "scene": "scenes/external/classroom.glb",
        "hdri": "assets/hdri/real/kloofendal_48d_partly_cloudy_puresky.hdr",
        "verion_integrator": "wavefront",
        "verion_label": "Verion PT (Wavefront + SAOH Light Tree)",
        "cycles_label": "Blender 4.5 Cycles (Metal GPU)",
        "max_depth": 8,
        "indirect_clamp": 0.0,
        "settings_note": "434 Objects + 85 Mats + Sunlit GI",
    },
    {
        "id": "dragon",
        "title": "Stanford Dragon — Transmissive Beer-Lambert Volume Glass & Specular",
        "scene": "scenes/external/DragonAttenuation.glb",
        "hdri": "assets/hdri/real/studio_small_08.hdr",
        "verion_integrator": "wavefront",
        "verion_label": "Verion PT (Wavefront Metal)",
        "cycles_label": "Blender 4.5 Cycles (Metal GPU)",
        "max_depth": 10,
        "indirect_clamp": 0.0,
        "settings_note": "KHR_materials_volume + Studio HDRI",
    },
    {
        "id": "cornell",
        "title": "Cornell Box — Classic Multi-Bounce Indirect Color Bleeding GI",
        "scene": "scenes/cornell_box.gltf",
        "hdri": None,
        "verion_integrator": "wavefront",
        "verion_label": "Verion PT (Wavefront Metal)",
        "cycles_label": "Blender 4.5 Cycles (Metal GPU)",
        "max_depth": 8,
        "indirect_clamp": 0.0,
        "settings_note": "Area Light + Multi-Bounce GI",
    },
]

AGX_INSET = (
    (0.84247906, 0.0784336, 0.07922375),
    (0.04232824, 0.87846864, 0.07916613),
    (0.04237565, 0.0784336, 0.879143),
)
AGX_OUTSET = (
    (1.196879, -0.09802088, -0.09902974),
    (-0.05289685, 1.1519031, -0.09896118),
    (-0.05297164, -0.09804345, 1.1510737),
)


def detect_machine_spec():
    cpu = "Apple Silicon"
    ram_gb = 0
    gpu_cores = ""
    try:
        cpu = subprocess.check_output(["sysctl", "-n", "machdep.cpu.brand_string"], text=True).strip()
        ram_bytes = int(subprocess.check_output(["sysctl", "-n", "hw.memsize"], text=True).strip())
        ram_gb = round(ram_bytes / (1024**3))
    except Exception:
        pass
    try:
        sp = subprocess.check_output(["system_profiler", "SPDisplaysDataType"], text=True)
        m = re.search(r"Total Number of Cores:\s*(\d+)", sp)
        if m:
            gpu_cores = f" ({m.group(1)}-core Metal GPU)"
    except Exception:
        pass
    ram_part = f", {ram_gb} GB RAM" if ram_gb else ""
    return f"{cpu}{gpu_cores}{ram_part}"


def find_blender():
    out = subprocess.check_output(["sh", str(ROOT / "scripts/blenders.sh")], text=True).strip()
    bins = [line.strip() for line in out.splitlines() if line.strip()]
    if not bins:
        raise SystemExit("No Blender executable found (set $BLENDER or install Blender LTS)")
    return bins[0]


def parse_cycles_pure_render_s(stdout_text, fallback_s):
    """Extracts pure Cycles GPU path-tracing time between `Sample 0/` and `Finished`."""
    t_start = None
    t_end = None
    pat = re.compile(r"Time:(\d+):(\d+\.\d+)\s*\|.*?(Sample 0/|Finished)")
    for m in pat.finditer(stdout_text):
        sec = int(m.group(1)) * 60.0 + float(m.group(2))
        if m.group(3).startswith("Sample 0/"):
            t_start = sec
        elif m.group(3) == "Finished":
            t_end = sec
    if t_start is not None and t_end is not None and t_end >= t_start:
        return max(t_end - t_start, 0.001)
    return fallback_s


def exr_to_agx_png(exr_path: Path, png_path: Path, width: int, height: int):
    """Applies Verion's exact AgX + sRGB OETF to a linear EXR (identical for Cycles & Verion)."""
    proc = subprocess.run(
        [
            "ffmpeg",
            "-v",
            "error",
            "-layer",
            "",
            "-i",
            str(exr_path),
            "-f",
            "rawvideo",
            "-pix_fmt",
            "gbrpf32le",
            "-",
        ],
        capture_output=True,
        check=True,
    )
    n = width * height
    floats = struct.unpack("<" + "f" * (n * 3), proc.stdout)
    g_arr = floats[0:n]
    b_arr = floats[n : 2 * n]
    r_arr = floats[2 * n : 3 * n]

    log2 = math.log2
    rgb = bytearray(n * 3)
    in00, in01, in02 = AGX_INSET[0]
    in10, in11, in12 = AGX_INSET[1]
    in20, in21, in22 = AGX_INSET[2]
    o00, o01, o02 = AGX_OUTSET[0]
    o10, o11, o12 = AGX_OUTSET[1]
    o20, o21, o22 = AGX_OUTSET[2]

    lum_sum = 0.0
    for i in range(n):
        r = r_arr[i]
        g = g_arr[i]
        b = b_arr[i]
        if r < 0.0:
            r = 0.0
        if g < 0.0:
            g = 0.0
        if b < 0.0:
            b = 0.0
        lum_sum += 0.2126 * r + 0.7152 * g + 0.0722 * b

        c0 = r * in00 + g * in01 + b * in02
        c1 = r * in10 + g * in11 + b * in12
        c2 = r * in20 + g * in21 + b * in22

        # Encode channel 0
        lv = (log2(c0 if c0 > 1e-10 else 1e-10) + 12.47393) / 16.5
        if lv < 0.0:
            lv = 0.0
        elif lv > 1.0:
            lv = 1.0
        x2 = lv * lv
        x4 = x2 * x2
        e0 = 15.5 * x4 * x2 - 40.14 * x4 * lv + 31.96 * x4 - 6.868 * x2 * lv + 0.4298 * x2 + 0.1191 * lv - 0.00232
        if e0 < 0.0:
            e0 = 0.0
        elif e0 > 1.0:
            e0 = 1.0

        # Encode channel 1
        lv = (log2(c1 if c1 > 1e-10 else 1e-10) + 12.47393) / 16.5
        if lv < 0.0:
            lv = 0.0
        elif lv > 1.0:
            lv = 1.0
        x2 = lv * lv
        x4 = x2 * x2
        e1 = 15.5 * x4 * x2 - 40.14 * x4 * lv + 31.96 * x4 - 6.868 * x2 * lv + 0.4298 * x2 + 0.1191 * lv - 0.00232
        if e1 < 0.0:
            e1 = 0.0
        elif e1 > 1.0:
            e1 = 1.0

        # Encode channel 2
        lv = (log2(c2 if c2 > 1e-10 else 1e-10) + 12.47393) / 16.5
        if lv < 0.0:
            lv = 0.0
        elif lv > 1.0:
            lv = 1.0
        x2 = lv * lv
        x4 = x2 * x2
        e2 = 15.5 * x4 * x2 - 40.14 * x4 * lv + 31.96 * x4 - 6.868 * x2 * lv + 0.4298 * x2 + 0.1191 * lv - 0.00232
        if e2 < 0.0:
            e2 = 0.0
        elif e2 > 1.0:
            e2 = 1.0

        v0 = e0 * o00 + e1 * o01 + e2 * o02
        v1 = e0 * o10 + e1 * o11 + e2 * o12
        v2 = e0 * o20 + e1 * o21 + e2 * o22

        v0 = (0.0 if v0 < 0.0 else (1.0 if v0 > 1.0 else v0)) ** 2.2
        v1 = (0.0 if v1 < 0.0 else (1.0 if v1 > 1.0 else v1)) ** 2.2
        v2 = (0.0 if v2 < 0.0 else (1.0 if v2 > 1.0 else v2)) ** 2.2

        s0 = v0 * 12.92 if v0 <= 0.0031308 else 1.055 * (v0 ** (1.0 / 2.4)) - 0.055
        s1 = v1 * 12.92 if v1 <= 0.0031308 else 1.055 * (v1 ** (1.0 / 2.4)) - 0.055
        s2 = v2 * 12.92 if v2 <= 0.0031308 else 1.055 * (v2 ** (1.0 / 2.4)) - 0.055

        o = i * 3
        rgb[o] = int((0.0 if s0 < 0.0 else (1.0 if s0 > 1.0 else s0)) * 255.0 + 0.5)
        rgb[o + 1] = int((0.0 if s1 < 0.0 else (1.0 if s1 > 1.0 else s1)) * 255.0 + 0.5)
        rgb[o + 2] = int((0.0 if s2 < 0.0 else (1.0 if s2 > 1.0 else s2)) * 255.0 + 0.5)

    subprocess.run(
        [
            "ffmpeg",
            "-y",
            "-v",
            "error",
            "-f",
            "rawvideo",
            "-pix_fmt",
            "rgb24",
            "-s",
            f"{width}x{height}",
            "-i",
            "-",
            str(png_path),
        ],
        input=bytes(rgb),
        check=True,
    )
    return lum_sum / n


def ff_escape(s: str) -> str:
    return (
        s.replace("\\", "\\\\")
        .replace(":", "\\:")
        .replace("'", "\\'")
        .replace("%", "\\%")
        .replace(",", "\\,")
    )


def make_wipe_clip(
    cycles_png: Path,
    verion_png: Path,
    out_mp4: Path,
    width: int,
    height: int,
    spec_line: str,
    cfg: dict,
    spp: int,
    cyc_s: float,
    ver_s: float,
    duration: float = 8.0,
    fps: int = 30,
):
    """Builds a smooth animated left/right wipe clip with Cycles on the LEFT, Verion on the
    RIGHT, a crisp moving divider line, and full spec / timing / settings HUD overlays."""
    font_mono = "/System/Library/Fonts/SFNSMono.ttf"
    font_sans = "/System/Library/Fonts/Supplemental/Arial.ttf"
    if not Path(font_mono).exists():
        font_mono = "/System/Library/Fonts/Menlo.ttc"

    ratio = cyc_s / max(ver_s, 1e-4)
    if ratio >= 1.0:
        speed_txt = f"({ratio:.2f}x faster)"
    else:
        speed_txt = f"({1.0 / ratio:.2f}x slower)"

    left_title = ff_escape(cfg["cycles_label"])
    left_time = ff_escape(f"GPU Render: {cyc_s:.2f}s  |  {spp} spp")
    right_title = ff_escape(cfg["verion_label"])
    right_time = ff_escape(f"GPU Render: {ver_s:.2f}s {speed_txt}")
    top_spec = ff_escape(f"HW: {spec_line}   |   {width}x{height}   |   {spp} spp   |   Tone Map: AgX   |   Denoise: Off")
    bottom_title = ff_escape(cfg["title"])
    clamp_str = "off" if cfg["indirect_clamp"] <= 0.0 else f"{cfg['indirect_clamp']:.0f}"
    bottom_cfg = ff_escape(
        f"Settings: {spp} spp  ·  max_depth={cfg['max_depth']}  ·  indirect_clamp={clamp_str}  ·  {cfg['settings_note']}"
    )

    # Smooth animated wipe x(T) in pixels (T = timestamp in seconds):
    #   0.0..1.0s: hold at 50%
    #   1.0..3.0s: sweep 50% -> 88% (reveal Cycles)
    #   3.0..5.5s: sweep 88% -> 12% (reveal Verion)
    #   5.5..7.0s: sweep 12% -> 50% (return to 50/50 split)
    #   7.0..8.0s: hold at 50%
    w_blend = (
        "if(lt(T,1.0),0.5*W,"
        "if(lt(T,3.0),W*(0.5+0.38*(0.5-0.5*cos(PI*(T-1.0)/2.0))),"
        "if(lt(T,5.5),W*(0.88-0.76*(0.5-0.5*cos(PI*(T-3.0)/2.5))),"
        "if(lt(T,7.0),W*(0.12+0.38*(0.5-0.5*cos(PI*(T-5.5)/1.5))),"
        "0.5*W))))"
    )
    fc = (
        f"[0:v]scale={width}:{height},setsar=1,format=gbrp[cyc];"
        f"[1:v]scale={width}:{height},setsar=1,format=gbrp[ver];"
        f"[cyc][ver]blend=all_expr='if(lt(abs(X-({w_blend})),1.5),255,if(lt(X,({w_blend})),A,B))',format=rgb24[wiped];"
        f"[wiped]"
        # Top hardware/global spec banner
        f"drawbox=x=0:y=0:w={width}:h=34:color=black@0.72:t=fill,"
        f"drawtext=fontfile='{font_mono}':text='{top_spec}':x=(w-text_w)/2:y=10:fontsize=14:fontcolor=white@0.92,"
        # Top-left Cycles badge
        f"drawbox=x=14:y=46:w=370:h=58:color=black@0.70:t=fill,"
        f"drawbox=x=14:y=46:w=4:h=58:color=0xFF8C42@1.0:t=fill,"
        f"drawtext=fontfile='{font_sans}':text='{left_title}':x=28:y=54:fontsize=17:fontcolor=white,"
        f"drawtext=fontfile='{font_mono}':text='{left_time}':x=28:y=78:fontsize=14:fontcolor=0xFFCC99,"
        # Top-right Verion badge
        f"drawbox=x={width - 394}:y=46:w=380:h=58:color=black@0.70:t=fill,"
        f"drawbox=x={width - 18}:y=46:w=4:h=58:color=0x38BDF8@1.0:t=fill,"
        f"drawtext=fontfile='{font_sans}':text='{right_title}':x={width - 380}:y=54:fontsize=17:fontcolor=white,"
        f"drawtext=fontfile='{font_mono}':text='{right_time}':x={width - 380}:y=78:fontsize=14:fontcolor=0x7DD3FC,"
        # Bottom scene + settings bar
        f"drawbox=x=0:y={height - 64}:w={width}:h=64:color=black@0.74:t=fill,"
        f"drawtext=fontfile='{font_sans}':text='{bottom_title}':x=20:y={height - 54}:fontsize=19:fontcolor=white,"
        f"drawtext=fontfile='{font_mono}':text='{bottom_cfg}':x=20:y={height - 26}:fontsize=14:fontcolor=0xCBD5E1,"
        f"format=yuv420p[out]"
    )

    subprocess.run(
        [
            "ffmpeg",
            "-y",
            "-v",
            "warning",
            "-loop",
            "1",
            "-t",
            f"{duration}",
            "-r",
            f"{fps}",
            "-i",
            str(cycles_png),
            "-loop",
            "1",
            "-t",
            f"{duration}",
            "-r",
            f"{fps}",
            "-i",
            str(verion_png),
            "-filter_complex",
            fc,
            "-map",
            "[out]",
            "-c:v",
            "libx264",
            "-preset",
            "medium",
            "-crf",
            "17",
            "-pix_fmt",
            "yuv420p",
            str(out_mp4),
        ],
        check=True,
    )


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--spp", type=int, default=2048)
    p.add_argument("--width", type=int, default=1280)
    p.add_argument("--height", type=int, default=720)
    p.add_argument("--out", default="renders/verion_vs_cycles_2048spp.mp4")
    p.add_argument("--force", action="store_true")
    p.add_argument("--refresh-verion", action="store_true")
    args = p.parse_args()

    blender_bin = find_blender()
    render_cli = ROOT / "target/release/render-cli"
    if not render_cli.exists():
        raise SystemExit("Build render-cli first: cargo build --release -p verion-render-cli")

    spec_line = detect_machine_spec()
    print(f"Machine spec: {spec_line}")
    print(f"Blender:      {blender_bin}")
    print(f"Target:       {args.width}x{args.height} @ {args.spp} spp")

    cache_dir = ROOT / "renders" / f"cache_{args.width}x{args.height}_{args.spp}spp"
    cache_dir.mkdir(parents=True, exist_ok=True)
    out_path = ROOT / args.out
    out_path.parent.mkdir(parents=True, exist_ok=True)

    summary = []
    clip_paths = []
    clip_dur = 8.0
    fade_dur = 0.5

    for cfg in SCENES:
        sid = cfg["id"]
        scene_file = ROOT / cfg["scene"]
        if not scene_file.exists():
            raise SystemExit(f"Missing scene: {scene_file} (run sh scripts/fetch_scenes.sh)")
        hdri_file = (ROOT / cfg["hdri"]) if cfg["hdri"] else None

        cyc_exr = cache_dir / f"{sid}_cycles.exr"
        cyc_json = cache_dir / f"{sid}_cycles.json"
        cyc_png = cache_dir / f"{sid}_cycles.png"

        ver_exr = cache_dir / f"{sid}_verion.exr"
        ver_json = cache_dir / f"{sid}_verion.json"
        ver_png = cache_dir / f"{sid}_verion.png"

        # 1) Render in Blender Cycles (Metal GPU)
        if args.force or not cyc_exr.exists() or not cyc_json.exists():
            print(f"\n[Cycles] Rendering {sid} ({args.width}x{args.height}, {args.spp} spp, depth={cfg['max_depth']})...")
            cmd = [
                blender_bin,
                "--background",
                "--python",
                str(ROOT / "scripts/cycles_render_gltf.py"),
                "--",
                "--scene",
                str(scene_file),
                "--output",
                str(cyc_exr),
                "--width",
                str(args.width),
                "--height",
                str(args.height),
                "--spp",
                str(args.spp),
                "--max-depth",
                str(cfg["max_depth"]),
                "--indirect-clamp",
                str(cfg["indirect_clamp"]),
                "--metrics",
                str(cyc_json),
            ]
            if hdri_file:
                cmd += ["--hdri", str(hdri_file)]
            proc = subprocess.run(cmd, capture_output=True, text=True, check=True)
            m = json.loads(cyc_json.read_text())
            m["pure_render_s"] = parse_cycles_pure_render_s(proc.stdout, m["render_s"])
            cyc_json.write_text(json.dumps(m, indent=2))
            print(f"  -> Cycles done: pure_render={m['pure_render_s']:.2f}s (total={m['render_s']:.2f}s)")
        else:
            m = json.loads(cyc_json.read_text())
            print(f"[Cycles] Cached {sid}: pure_render={m.get('pure_render_s', m['render_s']):.2f}s")
        cyc_s = float(m.get("pure_render_s", m["render_s"]))

        # 2) Render in Verion (Metal GPU)
        if args.force or args.refresh_verion or not ver_exr.exists() or not ver_json.exists():
            print(f"[Verion] Rendering {sid} ({cfg['verion_integrator']}, {args.width}x{args.height}, {args.spp} spp, depth={cfg['max_depth']})...")
            cmd = [
                str(render_cli),
                str(scene_file),
                "-o",
                str(ver_exr),
                "--width",
                str(args.width),
                "--height",
                str(args.height),
                "--spp",
                str(args.spp),
                "--max-depth",
                str(cfg["max_depth"]),
                "--integrator",
                cfg["verion_integrator"],
                "--metrics",
                str(ver_json),
            ]
            if cfg["indirect_clamp"] > 0.0:
                cmd += ["--mode", "interactive", "--indirect-clamp", str(cfg["indirect_clamp"])]
            if hdri_file:
                cmd += ["--hdri", str(hdri_file)]
            subprocess.run(cmd, check=True)
            vm = json.loads(ver_json.read_text())
            print(f"  -> Verion done: render={vm['render_s']:.2f}s (gpu={vm['gpu_s']:.2f}s, total={vm['total_s']:.2f}s)")
        else:
            vm = json.loads(ver_json.read_text())
            print(f"[Verion] Cached {sid}: render={vm['render_s']:.2f}s")
        ver_s = float(vm["render_s"])

        # 3) Identical AgX + sRGB tone mapping for both EXRs
        cyc_mean = exr_to_agx_png(cyc_exr, cyc_png, args.width, args.height)
        ver_mean = exr_to_agx_png(ver_exr, ver_png, args.width, args.height)
        print(f"  -> AgX PNGs ready (linear mean: Cycles={cyc_mean:.3f}, Verion={ver_mean:.3f})")

        # Save side-by-side contact image for quick inspection
        pair_png = cache_dir / f"{sid}_pair.png"
        subprocess.run(
            ["ffmpeg", "-y", "-v", "error", "-i", str(cyc_png), "-i", str(ver_png), "-filter_complex", "hstack", str(pair_png)],
            check=True,
        )

        # 4) Build animated wipe clip
        clip_mp4 = cache_dir / f"{sid}_clip.mp4"
        print(f"  -> Encoding wipe clip {clip_mp4.name}...")
        make_wipe_clip(
            cyc_png,
            ver_png,
            clip_mp4,
            args.width,
            args.height,
            spec_line,
            cfg,
            args.spp,
            cyc_s,
            ver_s,
            duration=clip_dur,
        )
        clip_paths.append(clip_mp4)
        summary.append(
            {
                "scene": sid,
                "verion_integrator": cfg["verion_integrator"],
                "max_depth": cfg["max_depth"],
                "cycles_render_s": round(cyc_s, 3),
                "verion_render_s": round(ver_s, 3),
                "speedup_vs_cycles": round(cyc_s / max(ver_s, 1e-4), 2),
                "cycles_mean": round(cyc_mean, 4),
                "verion_mean": round(ver_mean, 4),
            }
        )

    # 5) Concatenate all clips with smooth 0.5s crossfades
    print(f"\nAssembling final comparison video: {out_path}")
    inputs = []
    for cp in clip_paths:
        inputs += ["-i", str(cp)]
    if len(clip_paths) == 1:
        subprocess.run(["cp", str(clip_paths[0]), str(out_path)], check=True)
    else:
        fc_parts = []
        prev = "[0:v]"
        for i in range(1, len(clip_paths)):
            offset = i * (clip_dur - fade_dur)
            out_lbl = f"[v{i}]" if i < len(clip_paths) - 1 else "[vout]"
            fc_parts.append(
                f"{prev}[{i}:v]xfade=transition=fade:duration={fade_dur}:offset={offset:.2f}{out_lbl}"
            )
            prev = out_lbl
        subprocess.run(
            [
                "ffmpeg",
                "-y",
                "-v",
                "warning",
                *inputs,
                "-filter_complex",
                ";".join(fc_parts),
                "-map",
                "[vout]",
                "-c:v",
                "libx264",
                "-preset",
                "slow",
                "-crf",
                "16",
                "-pix_fmt",
                "yuv420p",
                "-movflags",
                "+faststart",
                str(out_path),
            ],
            check=True,
        )

    summary_path = cache_dir / "summary.json"
    summary_path.write_text(json.dumps({"spec": spec_line, "spp": args.spp, "scenes": summary}, indent=2))
    print("\n=== SUMMARY ===")
    for row in summary:
        print(
            f"  {row['scene']:10s} ({row['verion_integrator']:9s}, depth={row['max_depth']:2d}): "
            f"Cycles={row['cycles_render_s']:6.2f}s  Verion={row['verion_render_s']:6.2f}s  "
            f"({row['speedup_vs_cycles']:.2f}x)  mean=({row['cycles_mean']:.3f} vs {row['verion_mean']:.3f})"
        )
    print(f"\nWrote {out_path}")


if __name__ == "__main__":
    main()
