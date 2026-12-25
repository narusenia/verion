#!/bin/sh
# Compile shaders/aerion/*.slang to the Metal MSL committed under crates/aerion-metal/shaders
# and Vulkan SPIR-V 1.5 committed under crates/aerion-vulkan/shaders, so building Aerion never
# needs slangc at compile time.
#
# `check` compiles into a temp dir and verifies MSL byte-for-byte plus a normalized source
# checksum (`sources.cksum`) for SPIR-V (matching scripts/shaders.sh).
set -eu

mode=${1:-build}
metal=crates/aerion-metal/shaders
vulkan=crates/aerion-vulkan/shaders

COMPUTE_SHADERS="cull_indirect hiz_downsample resolve_gbuffer resolve_direct gi_trace gi_cache_resolve svgf_temporal svgf_atrous upsample_lighting upsample_stylize stylize_ambient_tex rc_restir_init rc_restir_spatial rc_probe_place rc_world_mark rc_world_trace rc_world_filter rc_probe_pdf rc_probe_trace rc_probe_filter rc_probe_sh rc_gather rc_gather_spec rc_sharc_resolve"

sources_sum() {
  for f in shaders/aerion/*.slang shaders/include/*.slang; do
    printf '%s ' "$f"
    tr -d '\r' < "$f" | cksum
  done
}

tmp=
if [ "$mode" = check ]; then
  tmp=$(mktemp -d)
  mkdir "$tmp/metal" "$tmp/vulkan"
  metal_dest=$tmp/metal
  vulkan_dest=$tmp/vulkan
else
  mkdir -p "$metal" "$vulkan"
  metal_dest=$metal
  vulkan_dest=$vulkan
fi

slangc shaders/aerion/vbuffer.slang \
  -target metal \
  -entry vsMain -stage vertex \
  -entry fsMain -stage fragment \
  -o "$metal_dest/vbuffer.metal"

slangc shaders/aerion/vbuffer.slang \
  -target spirv -profile spirv_1_5 \
  -entry vsMain -stage vertex \
  -entry fsMain -stage fragment \
  -o "$vulkan_dest/vbuffer.spv"

for name in $COMPUTE_SHADERS; do
  slangc "shaders/aerion/$name.slang" \
    -target metal \
    -entry "$name" -stage compute \
    -o "$metal_dest/$name.metal"
  slangc "shaders/aerion/$name.slang" \
    -target spirv -profile spirv_1_5 -capability spvRayQueryKHR \
    -entry "$name" -stage compute \
    -o "$vulkan_dest/$name.spv"
done

[ "$mode" = check ] || sources_sum > "$vulkan/sources.cksum"

if [ "$mode" = check ]; then
  status=0
  for f in "$tmp"/metal/*.metal; do
    cmp -s "$f" "$metal/$(basename "$f")" || {
      echo "stale: $metal/$(basename "$f") (run: mise run shaders)" >&2
      status=1
    }
  done
  [ "$(sources_sum)" = "$(tr -d '\r' < "$vulkan/sources.cksum")" ] || {
    echo "stale: $vulkan/*.spv (run: mise run shaders)" >&2
    status=1
  }
  rm -rf "$tmp"
  exit $status
fi
