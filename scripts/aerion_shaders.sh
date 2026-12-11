#!/bin/sh
# Compile shaders/aerion/*.slang to the Metal MSL committed under crates/aerion-metal/shaders,
# so building Aerion never needs slangc at compile time.
set -eu

metal=crates/aerion-metal/shaders
mkdir -p "$metal"

slangc shaders/aerion/vbuffer.slang \
  -target metal \
  -entry vsMain -stage vertex \
  -entry fsMain -stage fragment \
  -o "$metal/vbuffer.metal"

for name in cull_indirect hiz_downsample resolve_gbuffer resolve_direct gi_trace gi_cache_resolve svgf_temporal svgf_atrous upsample_lighting upsample_stylize stylize_ambient_tex volume_march; do
  slangc "shaders/aerion/$name.slang" \
    -target metal \
    -entry "$name" -stage compute \
    -o "$metal/$name.metal"
done
