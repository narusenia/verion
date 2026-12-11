#!/bin/sh
# Builds the Blender add-on as an extension zip for this machine's platform: the `verion` abi3 wheel
# goes into the extension (Blender installs it with the add-on), and `blender --command extension build`
# writes target/blender-extension/verion-<version>-<platform>.zip. Run it on each platform (macOS
# Apple silicon, Windows x64). Needs a Blender 4.5 or later (BLENDER=path overrides the search).
# Open Image Denoise is not bundled: Blender ships its own copy, which the add-on uses (native.py).
set -eu
case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) platform=macos-arm64 ;;
  MINGW*|MSYS*|CYGWIN*) platform=windows-x64 ;;
  *) echo "unsupported platform: $(uname -s)-$(uname -m)" >&2; exit 1 ;;
esac
blender=${BLENDER:-$(ls -d "$HOME"/Applications/Blender/stable/*/Blender.app/Contents/MacOS/Blender 2>/dev/null | tail -1)}
[ -x "${blender:-}" ] || { echo "set BLENDER to a Blender 4.5+ executable" >&2; exit 1; }

stage=target/blender-extension/stage
out=target/blender-extension
rm -rf "$out"; mkdir -p "$stage/wheels"
maturin build --release -q -m crates/verion-py/Cargo.toml -o "$out/wheel"
src_wheel=$(ls "$out"/wheel/*.whl)
rev=$(git rev-list --count HEAD 2>/dev/null || echo 0)
ext_ver="0.1.${rev}"
# Blender skips overwriting an installed wheel if its version string matches the previous install
# (e.g. 0.0.0 -> 0.0.0), leaving a stale verion.abi3.so behind. Re-tag the staged wheel and manifest
# with a monotonically increasing SemVer/PEP 440 build version so every package cleanly upgrades.
py=$(command -v python3 || command -v python)
wheel=$("$py" - "$src_wheel" "$stage/wheels" "$ext_ver" <<'PY'
import base64, hashlib, os, sys, zipfile

src_path, dst_dir, new_ver = sys.argv[1], sys.argv[2], sys.argv[3]
base = os.path.basename(src_path)
parts = base.split("-")
old_ver = parts[1]
parts[1] = new_ver
new_name = "-".join(parts)
dst_path = os.path.join(dst_dir, new_name)
old_dist = f"verion-{old_ver}.dist-info/"
new_dist = f"verion-{new_ver}.dist-info/"

records = []
with zipfile.ZipFile(src_path, "r") as zin, zipfile.ZipFile(dst_path, "w", compression=zipfile.ZIP_DEFLATED) as zout:
    for info in zin.infolist():
        name = info.filename
        if name.endswith("/RECORD"):
            continue
        data = zin.read(name)
        if name.startswith(old_dist):
            name = new_dist + name[len(old_dist):]
        if name == new_dist + "METADATA":
            text = data.decode("utf-8").replace(f"Version: {old_ver}\n", f"Version: {new_ver}\n", 1)
            data = text.encode("utf-8")
        new_info = zipfile.ZipInfo(name, date_time=info.date_time)
        new_info.external_attr = info.external_attr
        zout.writestr(new_info, data)
        digest = base64.urlsafe_b64encode(hashlib.sha256(data).digest()).rstrip(b"=").decode("ascii")
        records.append(f"{name},sha256={digest},{len(data)}\n")
    rec_name = new_dist + "RECORD"
    records.append(f"{rec_name},,\n")
    zout.writestr(rec_name, "".join(records).encode("utf-8"))
print(new_name)
PY
)
cp plugins/blender/verion_blender/*.py "$stage/"
# The manifest of the source tree has no wheel: stamp the build version, platform and wheel before
# its [permissions] table.
awk -v ver="$ext_ver" -v platform="$platform" -v wheel="$wheel" '
  /^version = / { printf "version = \"%s\"\n", ver; next }
  /^\[permissions\]/ { printf "platforms = [\"%s\"]\nwheels = [\"./wheels/%s\"]\n\n", platform, wheel }
  { print }' plugins/blender/verion_blender/blender_manifest.toml > "$stage/blender_manifest.toml"
"$blender" --factory-startup --command extension validate "$stage"
"$blender" --factory-startup --command extension build --source-dir "$stage" --output-dir "$out"
ls "$out"/*.zip

# Smoke test: install the zip into an empty Blender profile and render with it. The profile is a temporary
# directory, so the developer's Blender preferences are not touched.
profile=$(mktemp -d)
BLENDER_USER_RESOURCES=$profile "$blender" -b --command extension install-file -r user_default -e "$out"/verion-*.zip
BLENDER_USER_RESOURCES=$profile "$blender" -b --python plugins/blender/tests/smoke_installed.py 2>&1 | grep -E "SMOKE|Error|Traceback" || { rm -rf "$profile"; echo "smoke test failed" >&2; exit 1; }
rm -rf "$profile"
