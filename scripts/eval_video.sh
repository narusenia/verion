#!/bin/sh
# Video temporal stability evaluation (M8 item 1, REQ-QA-003).
# Generates a moving/deforming glTF scene, renders 8 frames at 24 fps for reference and stylized
# modes (high-spp reference, raw low-spp, and OIDN-only low-spp), and reports spatial MAE and
# temporal flicker RMS (overall, edge, flat). Needs a ray-tracing GPU and OIDN; not run in CI.
set -eu
out=target/video-eval
frames=${1:-8}
spp=${2:-16}
ref_spp=${3:-256}
mkdir -p "$out"
python3 -I scripts/gen_video_scene.py "$out/video.gltf"
cargo build --release -q -p verion-render-cli
cargo build --release -q -p verion-render-io --example video_eval
cli=./target/release/render-cli
eval_bin=./target/release/examples/video_eval

: > "$out/report.txt"

echo "== reference (${frames} frames @ 24fps, ${spp} spp vs ${ref_spp} spp)" | tee -a "$out/report.txt"
$cli "$out/video.gltf" -o "$out/ref_phys.exr" --mode reference --width 512 --height 384 --spp "$ref_spp" --frames "0..${frames}" --fps 24
$cli "$out/video.gltf" -o "$out/raw_phys.exr" --mode reference --width 512 --height 384 --spp "$spp" --frames "0..${frames}" --fps 24 --metrics "$out/raw_phys.json"
$cli "$out/video.gltf" -o "$out/oidn_phys.exr" --mode reference --width 512 --height 384 --spp "$spp" --denoise --frames "0..${frames}" --fps 24 --metrics "$out/oidn_phys.json"
{
  $eval_bin "$out/ref_phys" "$out/raw_phys" "$frames"
  $eval_bin "$out/ref_phys" "$out/oidn_phys" "$frames"
} | tee -a "$out/report.txt"

echo "== interactive (${frames} frames @ 24fps, ${spp} spp vs ${ref_spp} spp)" | tee -a "$out/report.txt"
$cli "$out/video.gltf" -o "$out/restir_phys.exr" --mode interactive --width 512 --height 384 --spp "$spp" --frames "0..${frames}" --fps 24 --metrics "$out/restir_phys.json"
$cli "$out/video.gltf" -o "$out/restir_oidn.exr" --mode interactive --width 512 --height 384 --spp "$spp" --denoise --frames "0..${frames}" --fps 24 --metrics "$out/restir_oidn.json"
$cli "$out/video.gltf" -o "$out/restir_temp_oidn.exr" --mode interactive --width 512 --height 384 --spp "$spp" --denoise --temporal --frames "0..${frames}" --fps 24 --metrics "$out/restir_temp_oidn.json"
{
  $eval_bin "$out/ref_phys" "$out/restir_phys" "$frames"
  $eval_bin "$out/ref_phys" "$out/restir_oidn" "$frames"
  $eval_bin "$out/ref_phys" "$out/restir_temp_oidn" "$frames"
} | tee -a "$out/report.txt"

echo "== stylized (${frames} frames @ 24fps, ${spp} spp vs ${ref_spp} spp)" | tee -a "$out/report.txt"
$cli "$out/video.gltf" -o "$out/ref_sty.exr" --mode stylized --width 512 --height 384 --spp "$ref_spp" --frames "0..${frames}" --fps 24
$cli "$out/video.gltf" -o "$out/raw_sty.exr" --mode stylized --width 512 --height 384 --spp "$spp" --frames "0..${frames}" --fps 24 --metrics "$out/raw_sty.json"
$cli "$out/video.gltf" -o "$out/oidn_sty_in.exr" --mode stylized --width 512 --height 384 --spp "$spp" --denoise --denoise-stage input --frames "0..${frames}" --fps 24 --metrics "$out/oidn_sty_in.json"
$cli "$out/video.gltf" -o "$out/oidn_sty_out.exr" --mode stylized --width 512 --height 384 --spp "$spp" --denoise --denoise-stage output --frames "0..${frames}" --fps 24 --metrics "$out/oidn_sty_out.json"
$cli "$out/video.gltf" -o "$out/temp_sty.exr" --mode stylized --width 512 --height 384 --spp "$spp" --temporal --frames "0..${frames}" --fps 24 --metrics "$out/temp_sty.json"
$cli "$out/video.gltf" -o "$out/temp_oidn_sty.exr" --mode stylized --width 512 --height 384 --spp "$spp" --denoise --denoise-stage input --temporal --frames "0..${frames}" --fps 24 --metrics "$out/temp_oidn_sty.json"
{
  $eval_bin "$out/ref_sty" "$out/raw_sty" "$frames"
  $eval_bin "$out/ref_sty" "$out/oidn_sty_in" "$frames"
  $eval_bin "$out/ref_sty" "$out/oidn_sty_out" "$frames"
  $eval_bin "$out/ref_sty" "$out/temp_sty" "$frames"
  $eval_bin "$out/ref_sty" "$out/temp_oidn_sty" "$frames"
} | tee -a "$out/report.txt"
