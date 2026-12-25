#!/bin/sh
# Downloads complex real-world benchmark scenes listed in scenes/external/SOURCES.md into
# scenes/external/ (ignored by git):
#   - Khronos glTF-Sample-Assets: Sponza (atrium GI), ABeautifulGame (chess),
#     DragonAttenuation (Beer-Lambert glass dragon), MosquitoInAmber (volumetric amber)
#   - Blender Official Classroom (CC0): downloaded and converted to GLB via scripts/blend_to_glb.py
#     whenever Blender is available (via scripts/blenders.sh or $BLENDER).
#
# Usage: scripts/fetch_scenes.sh
set -eu

out="scenes/external"
mkdir -p "$out"

fetch_glb() {
  name="$1"
  url="$2"
  dest="$out/$name.glb"
  if [ -f "$dest" ]; then
    echo "ok      $name.glb"
  else
    echo "fetch   $name.glb"
    curl -fsSL "$url" -o "$dest"
  fi
}

fetch_glb "DragonAttenuation" \
  "https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/DragonAttenuation/glTF-Binary/DragonAttenuation.glb"
fetch_glb "MosquitoInAmber" \
  "https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/MosquitoInAmber/glTF-Binary/MosquitoInAmber.glb"

if [ ! -d "$out/Sponza" ] || [ ! -d "$out/ABeautifulGame" ]; then
  echo "fetch   Sponza + ABeautifulGame (Khronos glTF-Sample-Assets)"
  tmp=$(mktemp -d /tmp/verion_gltf_XXXXXX)
  trap 'rm -rf "$tmp"' EXIT
  git clone --depth=1 --filter=blob:none --sparse \
    https://github.com/KhronosGroup/glTF-Sample-Assets.git "$tmp/repo"
  git -C "$tmp/repo" sparse-checkout set Models/Sponza/glTF Models/ABeautifulGame/glTF
  rm -rf "$out/Sponza" "$out/ABeautifulGame"
  cp -R "$tmp/repo/Models/Sponza/glTF" "$out/Sponza"
  cp -R "$tmp/repo/Models/ABeautifulGame/glTF" "$out/ABeautifulGame"
  rm -rf "$tmp"
  trap - EXIT
else
  echo "ok      Sponza + ABeautifulGame"
fi

# Patch hero interior camera & warm sunlight into Sponza (no embedded camera upstream) and
# an elevated 3/4 camera into ABeautifulGame so opening them in viewer/render-cli frames cleanly.
python3 - <<'PY'
import json, math
from pathlib import Path

def look_at_quat(eye, target, up=(0.0, 1.0, 0.0)):
    def vsub(a, b): return (a[0]-b[0], a[1]-b[1], a[2]-b[2])
    def vdot(a, b): return a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
    def vcross(a, b): return (a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0])
    def vnorm(a):
        l = math.sqrt(vdot(a, a))
        return (a[0]/l, a[1]/l, a[2]/l) if l > 1e-12 else (0.0, 1.0, 0.0)
    z = vnorm(vsub(eye, target))
    x = vnorm(vcross(up, z))
    y = vcross(z, x)
    m00, m01, m02 = x[0], y[0], z[0]
    m10, m11, m12 = x[1], y[1], z[1]
    m20, m21, m22 = x[2], y[2], z[2]
    tr = m00 + m11 + m22
    if tr > 0.0:
        s = math.sqrt(tr + 1.0) * 2.0
        return [(m21 - m12)/s, (m02 - m20)/s, (m10 - m01)/s, 0.25*s]
    elif m00 > m11 and m00 > m22:
        s = math.sqrt(1.0 + m00 - m11 - m22) * 2.0
        return [0.25*s, (m01 + m10)/s, (m02 + m20)/s, (m21 - m12)/s]
    elif m11 > m22:
        s = math.sqrt(1.0 + m11 - m00 - m22) * 2.0
        return [(m01 + m10)/s, 0.25*s, (m12 + m21)/s, (m02 - m20)/s]
    else:
        s = math.sqrt(1.0 + m22 - m00 - m11) * 2.0
        return [(m02 + m20)/s, (m12 + m21)/s, 0.25*s, (m10 - m01)/s]

sponza_path = Path("scenes/external/Sponza/Sponza.gltf")
if sponza_path.exists():
    g = json.loads(sponza_path.read_text())
    if not g.get("cameras"):
        eye = (-9.2, 2.2, -0.35)
        tgt = (4.0, 3.1, 0.25)
        g["cameras"] = [{
            "name": "verion_atrium_cam",
            "type": "perspective",
            "perspective": {"yfov": math.radians(52.0), "znear": 0.1, "aspectRatio": 16.0 / 9.0},
        }]
        cam_idx = len(g["nodes"])
        g["nodes"].append({
            "name": "verion_atrium_cam",
            "camera": 0,
            "translation": list(eye),
            "rotation": look_at_quat(eye, tgt),
        })
        ext_used = g.setdefault("extensionsUsed", [])
        if "KHR_lights_punctual" not in ext_used:
            ext_used.append("KHR_lights_punctual")
        g.setdefault("extensions", {})["KHR_lights_punctual"] = {
            "lights": [{
                "name": "verion_sun",
                "type": "directional",
                "color": [1.0, 0.93, 0.80],
                "intensity": 12.0,
            }]
        }
        sun_idx = len(g["nodes"])
        g["nodes"].append({
            "name": "verion_sun",
            "rotation": look_at_quat((4.0, 14.0, 3.2), (0.0, 0.0, 0.0)),
            "extensions": {"KHR_lights_punctual": {"light": 0}},
        })
        g["scenes"][g.get("scene", 0)]["nodes"].extend([cam_idx, sun_idx])
        sponza_path.write_text(json.dumps(g))
        print("patched Sponza.gltf (interior atrium camera + directional sun)")

chess_path = Path("scenes/external/ABeautifulGame/ABeautifulGame.gltf")
if chess_path.exists():
    g = json.loads(chess_path.read_text())
    if not g.get("cameras"):
        eye = (0.38, 0.30, 0.44)
        tgt = (0.0, 0.05, 0.0)
        g["cameras"] = [{
            "name": "verion_chess_cam",
            "type": "perspective",
            "perspective": {"yfov": math.radians(38.0), "znear": 0.01, "aspectRatio": 16.0 / 9.0},
        }]
        cam_idx = len(g["nodes"])
        g["nodes"].append({
            "name": "verion_chess_cam",
            "camera": 0,
            "translation": list(eye),
            "rotation": look_at_quat(eye, tgt),
        })
        g["scenes"][g.get("scene", 0)]["nodes"].append(cam_idx)
        chess_path.write_text(json.dumps(g))
        print("patched ABeautifulGame.gltf (3/4 tabletop camera)")
PY

# Optional: Blender Official Classroom (CC0) -> scenes/external/classroom.glb
if [ ! -f "$out/classroom.glb" ]; then
  blender_bin=$(sh scripts/blenders.sh 2>/dev/null | head -n 1 || true)
  if [ -n "$blender_bin" ] && [ -x "$blender_bin" ]; then
    echo "fetch   Blender Official Classroom (CC0) -> classroom.glb"
    tmp=$(mktemp -d /tmp/verion_classroom_XXXXXX)
    trap 'rm -rf "$tmp"' EXIT
    curl -fsSL "https://download.blender.org/demo/test/classroom.zip" -o "$tmp/classroom.zip"
    unzip -oq "$tmp/classroom.zip" -d "$tmp"
    "$blender_bin" --background "$tmp/classroom/classroom.blend" \
      --python scripts/blend_to_glb.py -- "$out/classroom.glb"
    rm -rf "$tmp"
    trap - EXIT
  else
    echo "skip    classroom.glb (install Blender or set \$BLENDER to convert classroom.blend)"
  fi
else
  echo "ok      classroom.glb"
fi
