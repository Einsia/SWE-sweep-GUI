#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd "$(dirname "$0")" && pwd)
asset="$script_dir/assets/godot"
expected=590fb2d57cef25b61fb9d2892ae599842b4b80b6b0a766eef770824b7b62d67c
actual=$(sha256sum "$asset")
actual=${actual%% *}
test "$actual" = "$expected"

export DEBIAN_FRONTEND=noninteractive
[[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
/opt/swe-gui/bin/apt-build update
/opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  libx11-6 libxcursor1 libxinerama1 libxrandr2 libxi6 \
  libgl1 libvulkan1 libasound2 libpulse0 libudev1 \
  libfontconfig1 libfreetype6 ca-certificates

build_root=/var/lib/swe-gui/build/godot
app_root=/opt/swe-gui/apps/godot
bin_root=/opt/swe-gui/bin
install -d -m 0700 "$build_root"
install -d "$app_root" "$bin_root"
install -m 0755 "$asset" "$app_root/godot"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/godot"
version=$("$app_root/godot" --version)
test "$version" = "4.8.beta.custom_build.b7666f8f6"
install -d -o qa -g qa /home/qa/work/godot-sample
cp -a "$script_dir/assets/sample-project/." /home/qa/work/godot-sample/
chown -R qa:qa /home/qa/work/godot-sample

python3 - "$app_root/install-receipt.json" "$expected" "$version" <<'PY'
import json
import os
from pathlib import Path
import sys
import tempfile

path = Path(sys.argv[1])
receipt = {
    "app": "godot",
    "build_result": "success",
    "source_commit": "b7666f8f69de15e8af8a56e55d0ff2853a67ff86",
    "version": sys.argv[3],
    "binary_sha256": sys.argv[2],
    "build_identity": "reused exact binary from selected fixed-pin source-build runtime bundle",
    "entrypoint": "/opt/swe-gui/bin/godot",
    "ordinary_project": "/home/qa/work/godot-sample",
}
with tempfile.NamedTemporaryFile("w", dir=path.parent, prefix=".install-receipt.", delete=False) as stream:
    json.dump(receipt, stream, indent=2)
    stream.write("\n")
    temporary = stream.name
os.replace(temporary, path)
PY

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/godot
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
