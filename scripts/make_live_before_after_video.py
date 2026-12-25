#!/usr/bin/env python3
"""Records a real-time LIVE progressive rendering comparison video using pure ffmpeg (zero deps):
  LEFT:  Previous Verion (commit 96fbd81)
  RIGHT: New Verion (current HEAD with SAOH Light Tree, Deferred WF Shadows, BSDF Spec,
         6-7x Faster VCM, Path Guiding, Shadow Catcher, Volumes, Hair, Procedural Shader Graph)

Both binaries run head-to-head on the exact same GPU and classic benchmark scenes for the same
real-time GPU budget (default 10.0s per scene at 1280x720 -> displayed uncropped side-by-side in
1920x680 @ 30 FPS with live ticking GPU clock, live spp counters, and live speedup badge!),
followed by a finale showcase of the brand-new Phase 4/5/6 rendering features.
"""

import argparse
import json
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

LIVE_SCENES = [
    {
        "id": "classroom",
        "title": "Blender Official Classroom — 434 Objects Sunlit Interior GI",
        "scene": "scenes/external/classroom.glb",
        "hdri": "assets/hdri/real/kloofendal_48d_partly_cloudy_puresky.hdr",
        "integrator": "wavefront",
        "max_depth": 8,
        "note": "Wavefront PT  |  SAOH Light Tree + Deferred Shadows + BSDF Spec",
    },
    {
        "id": "sponza",
        "title": "Crytek Sponza Atrium — 262k Triangles Multi-Bounce Architectural GI",
        "scene": "scenes/external/Sponza/Sponza.gltf",
        "hdri": "assets/hdri/real/kloofendal_48d_partly_cloudy_puresky.hdr",
        "integrator": "wavefront",
        "max_depth": 8,
        "note": "Wavefront PT  |  262k Tris + Sun + Sky HDRI",
    },
    {
        "id": "chess",
        "title": "Khronos A Beautiful Game — Glass, Clearcoat, Marble & glTF AO",
        "scene": "scenes/external/ABeautifulGame/ABeautifulGame.gltf",
        "hdri": "assets/hdri/real/studio_small_08.hdr",
        "integrator": "wavefront",
        "max_depth": 10,
        "note": "Wavefront PT  |  KHR_materials_volume + occlusionTexture",
    },
    {
        "id": "dragon",
        "title": "Stanford Dragon — Transmissive Beer-Lambert Volume Glass & Specular",
        "scene": "scenes/external/DragonAttenuation.glb",
        "hdri": "assets/hdri/real/studio_small_08.hdr",
        "integrator": "wavefront",
        "max_depth": 10,
        "note": "Wavefront PT  |  Beer-Lambert Volume Attenuation",
    },
    {
        "id": "diamond",
        "title": "Diamond Showcase — 57-Facet Tolkowsky TIR & Spectral Fire (Verion RT VCM)",
        "scene": "scenes/diamond_showcase.gltf",
        "hdri": None,
        "integrator": "vcm",
        "max_depth": 12,
        "note": "Verion RT VCM  |  1/4 Light Paths + Header Reject + Stratified VM",
    },
    {
        "id": "caustics",
        "title": "Optical Caustics Lab — Ring Cardioid, Prism Rainbow & SDS Pool (Verion RT VCM)",
        "scene": "scenes/caustics_showcase.gltf",
        "hdri": None,
        "integrator": "vcm",
        "max_depth": 10,
        "note": "Verion RT VCM  |  Dual-APPM SDS + Hero Wavelength Dispersion",
    },
]

FEATURE_SHOWCASE = [
    {
        "id": "feat_volumes",
        "title": "NEW: Heterogeneous 3D Volumes — DDA Woodcock Delta Tracking & Ratio Tracking",
        "scene": "scenes/volume_showcase.gltf",
        "hdri": "assets/hdri/real/venice_sunset.hdr",
        "max_depth": 14,
        "spp": 256,
        "note": "Sunlit Cumulus Cloud (HG g=0.62) + Planck Blackbody Fire & Smoke Plume",
    },
    {
        "id": "feat_hair",
        "title": "NEW: Catmull-Rom Hair Curves, Chiang (2016) Hair BSDF & True Micro-Displacement",
        "scene": "scenes/hair_subdiv_showcase.gltf",
        "hdri": "assets/hdri/real/studio_small_08.hdr",
        "max_depth": 12,
        "spp": 256,
        "note": "5,400 Tapered Strands (Blonde / Auburn / Espresso) + 4-Level Displaced Sculpt",
    },
    {
        "id": "feat_shader_graph",
        "title": "NEW: GPU Procedural Shader Node Graph VM — Zero Image Textures",
        "scene": "scenes/shader_graph_showcase.gltf",
        "hdri": "assets/hdri/real/studio_small_08.hdr",
        "max_depth": 8,
        "spp": 256,
        "note": "Wave Marble | Ring Walnut Wood | Voronoi Distance-to-Edge Stone | 3D Checker",
    },
]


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


def ff_escape(s: str) -> str:
    return (
        s.replace("\\", "\\\\")
        .replace(":", "\\:")
        .replace("'", "\\'")
        .replace("%", "\\%")
        .replace(",", "\\,")
    )


def fonts():
    mono = "/System/Library/Fonts/SFNSMono.ttf"
    if not Path(mono).exists():
        mono = "/System/Library/Fonts/Menlo.ttc"
    sans = "/System/Library/Fonts/Supplemental/Arial.ttf"
    if not Path(sans).exists():
        sans = mono
    return mono, sans


def run_progressive_capture(bin_path: Path, cfg: dict, out_dir: Path, width: int, height: int, budget: float, max_spp: int):
    tl_path = out_dir / "timeline.json"
    if tl_path.exists():
        return json.loads(tl_path.read_text())
    out_dir.mkdir(parents=True, exist_ok=True)
    cmd = [
        str(bin_path),
        str(ROOT / cfg["scene"]),
        "-o",
        str(out_dir / "final.exr"),
        "--width",
        str(width),
        "--height",
        str(height),
        "--spp",
        str(max_spp),
        "--max-depth",
        str(cfg["max_depth"]),
        "--integrator",
        cfg["integrator"],
        "--progressive-dir",
        str(out_dir),
        "--progressive-budget",
        f"{budget:.2f}",
    ]
    if cfg["hdri"]:
        cmd += ["--hdri", str(ROOT / cfg["hdri"])]
    subprocess.run(cmd, check=True)
    return json.loads(tl_path.read_text())


def build_pane_stream(
    snap_dir: Path,
    tl: list,
    out_mp4: Path,
    pane_w: int,
    pane_h: int,
    header_h: int,
    title: str,
    accent_hex: str,
    bg_hex: str,
    text_hex: str,
    rate_spp_s: float,
    extra_tag: str,
    budget: float,
    hold_end: float,
    fps: int = 30,
):
    """Builds a single annotated live-progress pane stream (`pane_w x (pane_h + header_h)`)
    at exact GPU wall-clock timestamps using ffmpeg's concat demuxer."""
    font_mono, font_sans = fonts()
    total_dur = budget + hold_end
    baked_dir = snap_dir / "baked"
    baked_dir.mkdir(exist_ok=True)

    # 0. Black initial frame before first sample completes
    entries = []
    first_t = max(0.0, min(float(tl[0]["gpu_s"]), budget))
    if first_t > 0.02:
        init_png = baked_dir / "init.png"
        t_esc = ff_escape(title)
        c_esc = ff_escape(f"   0 spp  ({rate_spp_s:5.1f} spp/s){extra_tag}")
        subprocess.run(
            [
                "ffmpeg", "-y", "-v", "error",
                "-f", "lavfi", "-i", f"color=c=0x0C0E12:s={pane_w}x{pane_h + header_h}:d=0.04",
                "-vf", (
                    f"drawbox=x=0:y=0:w={pane_w}:h={header_h}:color={bg_hex}:t=fill,"
                    f"drawbox=x=0:y=0:w=5:h={header_h}:color={accent_hex}:t=fill,"
                    f"drawtext=fontfile='{font_sans}':text='{t_esc}':x=16:y=10:fontsize=18:fontcolor=white,"
                    f"drawtext=fontfile='{font_mono}':text='{c_esc}':x=w-text_w-14:y=12:fontsize=15:fontcolor={text_hex}"
                ),
                "-frames:v", "1", str(init_png),
            ],
            check=True,
        )
        entries.append((init_png, first_t))

    for i, item in enumerate(tl):
        t0 = float(item["gpu_s"])
        if t0 >= budget and i > 0:
            break
        t1 = float(tl[i + 1]["gpu_s"]) if i + 1 < len(tl) else total_dur
        if i + 1 < len(tl) and t1 > budget:
            # Last frame before budget holds through budget + hold_end
            t1 = total_dur
        dur = max(t1 - t0, 1.0 / fps)
        spp = int(item["spp"])
        out_png = baked_dir / f"snap_{i:04d}.png"
        t_esc = ff_escape(title)
        c_esc = ff_escape(f"{spp:4d} spp  ({rate_spp_s:5.1f} spp/s){extra_tag}")
        subprocess.run(
            [
                "ffmpeg", "-y", "-v", "error",
                "-i", str(snap_dir / item["frame"]),
                "-vf", (
                    f"scale={pane_w}:{pane_h}:flags=lanczos,"
                    f"pad={pane_w}:{pane_h + header_h}:0:{header_h}:color=0x0E1016,"
                    f"drawbox=x=0:y=0:w={pane_w}:h={header_h}:color={bg_hex}:t=fill,"
                    f"drawbox=x=0:y=0:w=5:h={header_h}:color={accent_hex}:t=fill,"
                    f"drawtext=fontfile='{font_sans}':text='{t_esc}':x=16:y=10:fontsize=18:fontcolor=white,"
                    f"drawtext=fontfile='{font_mono}':text='{c_esc}':x=w-text_w-14:y=12:fontsize=15:fontcolor={text_hex}"
                ),
                "-frames:v", "1", str(out_png),
            ],
            check=True,
        )
        entries.append((out_png, dur))

    # Write concat manifest (repeat last file per ffmpeg concat spec)
    lines = []
    for p, dur in entries:
        lines.append(f"file '{p.resolve()}'")
        lines.append(f"duration {dur:.4f}")
    lines.append(f"file '{entries[-1][0].resolve()}'")
    manifest = baked_dir / "concat.txt"
    manifest.write_text("\n".join(lines) + "\n")

    subprocess.run(
        [
            "ffmpeg", "-y", "-v", "error",
            "-f", "concat", "-safe", "0", "-i", str(manifest),
            "-vf", f"fps={fps},format=yuv420p",
            "-t", f"{total_dur:.3f}",
            "-c:v", "libx264", "-preset", "fast", "-crf", "14",
            str(out_mp4),
        ],
        check=True,
    )


def encode_live_scene_clip(
    cfg: dict,
    old_dir: Path,
    old_tl: list,
    new_dir: Path,
    new_tl: list,
    out_mp4: Path,
    spec_line: str,
    width: int,
    height: int,
    budget: float,
    fps: int = 30,
    hold_end: float = 2.0,
):
    canvas_w, canvas_h = 1920, 700
    pane_w, pane_h = 936, 526
    header_h = 40
    left_x, right_x = 16, 16 + pane_w + 16
    top_y = 46

    old_rate = old_tl[-1]["spp"] / max(float(old_tl[-1]["gpu_s"]), 1e-4)
    new_rate = new_tl[-1]["spp"] / max(float(new_tl[-1]["gpu_s"]), 1e-4)
    speedup = new_rate / max(old_rate, 1e-6)

    old_pane = old_dir / "pane.mp4"
    new_pane = new_dir / "pane.mp4"
    build_pane_stream(
        old_dir, old_tl, old_pane, pane_w, pane_h, header_h,
        "BEFORE — Verion (96fbd81)", "0xF97316", "0x181C24", "0xFDBA74",
        old_rate, "", budget, hold_end, fps,
    )
    build_pane_stream(
        new_dir, new_tl, new_pane, pane_w, pane_h, header_h,
        "AFTER — Verion (New)", "0x38BDF8", "0x14202E", "0x7DD3FC",
        new_rate, f"  |  {speedup:.2f}x FASTER", budget, hold_end, fps,
    )

    font_mono, font_sans = fonts()
    top_txt = ff_escape(
        f"LIVE GPU RENDER RACE  |  HW: {spec_line}  |  {width}x{height}  |  Tone Map: AgX  |  Denoise: Off"
    )
    title_txt = ff_escape(cfg["title"])
    sub_txt = ff_escape(f"max_depth={cfg['max_depth']}  |  {cfg['note']}")
    total_dur = budget + hold_end
    bar_y = top_y + header_h + pane_h + 10

    # Compose 1920x700 with live ticking GPU stopwatch + animated progress bar
    fc = (
        f"color=c=0x0E1016:s={canvas_w}x{canvas_h}:r={fps}:d={total_dur:.3f}[bg];"
        f"[bg][0:v]overlay={left_x}:{top_y}:shortest=1[l];"
        f"[l][1:v]overlay={right_x}:{top_y}:shortest=1[lr];"
        f"[lr]"
        f"drawbox=x=0:y=0:w={canvas_w}:h=40:color=0x0A0C10:t=fill,"
        f"drawtext=fontfile='{font_mono}':text='{top_txt}':x=20:y=12:fontsize=14:fontcolor=0xE2E8F0,"
        f"drawbox=x={canvas_w - 305}:y=4:w=290:h=32:color=0x1E293B:t=fill,"
        f"drawtext=fontfile='{font_mono}':text='GPU TIME\\: %{{eif\\:min(t,{budget:.1f})\\:d}}.0s / {budget:.0f}s':x={canvas_w - 285}:y=12:fontsize=15:fontcolor=0x7DD3FC,"
        f"drawbox=x=16:y={bar_y}:w={canvas_w - 32}:h=6:color=0x262D3A:t=fill,"
        f"drawtext=fontfile='{font_sans}':text='{title_txt}':x=20:y={bar_y + 14}:fontsize=21:fontcolor=white,"
        f"drawtext=fontfile='{font_mono}':text='{sub_txt}':x=20:y={bar_y + 44}:fontsize=14:fontcolor=0x94A3B8,"
        f"format=yuv420p[out]"
    )
    subprocess.run(
        [
            "ffmpeg", "-y", "-v", "warning",
            "-i", str(old_pane), "-i", str(new_pane),
            "-filter_complex", fc,
            "-map", "[out]",
            "-t", f"{total_dur:.3f}",
            "-c:v", "libx264", "-preset", "medium", "-crf", "16", "-pix_fmt", "yuv420p",
            str(out_mp4),
        ],
        check=True,
    )
    return {
        "scene": cfg["id"],
        "integrator": cfg["integrator"],
        "old_spp": old_tl[-1]["spp"],
        "old_gpu_s": round(float(old_tl[-1]["gpu_s"]), 3),
        "old_spp_per_s": round(old_rate, 2),
        "new_spp": new_tl[-1]["spp"],
        "new_gpu_s": round(float(new_tl[-1]["gpu_s"]), 3),
        "new_spp_per_s": round(new_rate, 2),
        "speedup": round(speedup, 2),
    }


def encode_feature_showcase_clips(new_bin: Path, cache_dir: Path, spec_line: str, duration: float = 5.0):
    canvas_w, canvas_h = 1920, 700
    font_mono, font_sans = fonts()
    clips = []
    for feat in FEATURE_SHOWCASE:
        fid = feat["id"]
        fdir = cache_dir / fid
        fdir.mkdir(parents=True, exist_ok=True)
        exr = fdir / "out.exr"
        if not (fdir / "timeline.json").exists():
            cmd = [
                str(new_bin),
                str(ROOT / feat["scene"]),
                "-o",
                str(exr),
                "--width",
                "1280",
                "--height",
                "720",
                "--spp",
                str(feat["spp"]),
                "--max-depth",
                str(feat["max_depth"]),
                "--integrator",
                "wavefront",
                "--hdri",
                str(ROOT / feat["hdri"]),
                "--progressive-dir",
                str(fdir),
                "--progressive-budget",
                "999.0",
            ]
            subprocess.run(cmd, check=True)
        tl = json.loads((fdir / "timeline.json").read_text())
        last = tl[-1]
        src_ppm = fdir / last["frame"]
        clip_mp4 = fdir / "clip.mp4"
        top_txt = ff_escape(
            f"NEW CAPABILITIES SHOWCASE  |  HW: {spec_line}  |  1280x720 @ {last['spp']} spp ({float(last['gpu_s']):.2f}s GPU)  |  AgX"
        )
        title_txt = ff_escape(feat["title"])
        sub_txt = ff_escape(feat["note"])
        subprocess.run(
            [
                "ffmpeg", "-y", "-v", "warning",
                "-loop", "1", "-t", f"{duration}", "-r", "30", "-i", str(src_ppm),
                "-vf", (
                    f"scale=1002:564:flags=lanczos,"
                    f"pad={canvas_w}:{canvas_h}:(ow-iw)/2:46:color=0x0C0E14,"
                    f"drawbox=x=0:y=0:w={canvas_w}:h=40:color=0x0A0C10:t=fill,"
                    f"drawtext=fontfile='{font_mono}':text='{top_txt}':x=20:y=12:fontsize=14:fontcolor=0x7DD3FC,"
                    f"drawtext=fontfile='{font_sans}':text='{title_txt}':x=24:y=620:fontsize=21:fontcolor=white,"
                    f"drawtext=fontfile='{font_mono}':text='{sub_txt}':x=24:y=652:fontsize=14:fontcolor=0x94A3B8,"
                    f"format=yuv420p"
                ),
                "-c:v", "libx264", "-preset", "medium", "-crf", "16", "-pix_fmt", "yuv420p",
                str(clip_mp4),
            ],
            check=True,
        )
        clips.append(clip_mp4)
    return clips


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--old-bin", required=True, help="Path to old render-cli binary (commit 96fbd81)")
    ap.add_argument("--new-bin", default=str(ROOT / "target/release/render-cli"))
    ap.add_argument("--width", type=int, default=1280)
    ap.add_argument("--height", type=int, default=720)
    ap.add_argument("--budget", type=float, default=10.0, help="Live GPU render race seconds per scene")
    ap.add_argument("--out", default="renders/verion_before_vs_after_live.mp4")
    args = ap.parse_args()

    old_bin = Path(args.old_bin)
    new_bin = Path(args.new_bin)
    spec_line = detect_machine_spec()
    cache_dir = ROOT / "renders" / f"live_before_after_{args.width}x{args.height}_{int(args.budget)}s"
    cache_dir.mkdir(parents=True, exist_ok=True)

    print(f"Machine: {spec_line}")
    print(f"Old bin: {old_bin}")
    print(f"New bin: {new_bin}")

    clips = []
    summary = []
    for cfg in LIVE_SCENES:
        sid = cfg["id"]
        print(f"\n=== Live Race: {sid} ({cfg['integrator']}, {args.width}x{args.height}, {args.budget}s GPU budget) ===")
        old_dir = cache_dir / f"{sid}_old"
        new_dir = cache_dir / f"{sid}_new"
        print("  [Old 96fbd81] capturing progressive frames...")
        old_tl = run_progressive_capture(old_bin, cfg, old_dir, args.width, args.height, args.budget, 2048)
        print(f"    -> Old reached {old_tl[-1]['spp']} spp in {float(old_tl[-1]['gpu_s']):.2f}s ({len(old_tl)} snaps)")
        print("  [New HEAD] capturing progressive frames...")
        new_tl = run_progressive_capture(new_bin, cfg, new_dir, args.width, args.height, args.budget, 2048)
        print(f"    -> New reached {new_tl[-1]['spp']} spp in {float(new_tl[-1]['gpu_s']):.2f}s ({len(new_tl)} snaps)")

        clip_mp4 = cache_dir / f"{sid}_live.mp4"
        stats = encode_live_scene_clip(
            cfg, old_dir, old_tl, new_dir, new_tl, clip_mp4, spec_line, args.width, args.height, args.budget
        )
        print(f"  -> Speedup: {stats['speedup']:.2f}x ({stats['old_spp_per_s']:.1f} -> {stats['new_spp_per_s']:.1f} spp/s)")
        clips.append(clip_mp4)
        summary.append(stats)

    print("\n=== Encoding New Features Showcase (Volumes, Hair & Subdiv, Procedural Shader Graph) ===")
    clips.extend(encode_feature_showcase_clips(new_bin, cache_dir, spec_line, duration=5.0))

    out_path = ROOT / args.out
    out_path.parent.mkdir(parents=True, exist_ok=True)
    concat_file = cache_dir / "concat.txt"
    concat_file.write_text("\n".join(f"file '{c.resolve()}'" for c in clips) + "\n")
    subprocess.run(
        [
            "ffmpeg", "-y", "-v", "warning",
            "-f", "concat", "-safe", "0", "-i", str(concat_file),
            "-c:v", "libx264", "-preset", "slow", "-crf", "16", "-pix_fmt", "yuv420p", "-movflags", "+faststart",
            str(out_path),
        ],
        check=True,
    )
    (cache_dir / "summary.json").write_text(json.dumps({"spec": spec_line, "budget_s": args.budget, "scenes": summary}, indent=2))
    print(f"\nWrote live Before-vs-After comparison video: {out_path}")
    for row in summary:
        print(f"  {row['scene']:10s} ({row['integrator']:9s}): {row['old_spp_per_s']:6.1f} -> {row['new_spp_per_s']:6.1f} spp/s  ({row['speedup']:.2f}x FASTER)")


if __name__ == "__main__":
    main()
