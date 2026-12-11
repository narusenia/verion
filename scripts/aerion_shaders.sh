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

slangc shaders/aerion/resolve_direct.slang \
  -target metal \
  -entry resolve_direct -stage compute \
  -o "$metal/resolve_direct.metal"
