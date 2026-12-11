#!/usr/bin/env bash
set -Eeuo pipefail

software_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
archive="$software_dir/assets/runtime-bundle.tar.gz"
sample="$software_dir/assets/scattering.txt"
app=/opt/swe-gui/apps/sasview
legacy=/opt/swe-gui/app
build=/var/lib/swe-gui/build/sasview
expected_hash=8d20d02627a457e572e8b59c336a3161e2c474cc77f4514d53d70b3aa43ed69a
pin=18c1064ea2703f8d10ade687913a55d5112056c8

test "$(id -u)" -eq 0
test -f "$archive"
test -f "$sample"
printf '%s  %s\n' "$expected_hash" "$archive" | sha256sum --check --status
if [[ -e "$app" || -e "$legacy" || -L "$legacy" ]]; then
    echo 'SasView install path already exists; refusing to replace it' >&2
    exit 1
fi

export DEBIAN_FRONTEND=noninteractive
/opt/swe-gui/bin/apt-build update
/opt/swe-gui/bin/apt-build install -y --no-install-recommends libgl1 libopengl0 libegl1 libxcb-cursor0 libxkbcommon-x11-0 libxcb-xinerama0 ocl-icd-libopencl1 libgomp1
install -d -m 0700 "$build"
install -d -m 0755 /opt/swe-gui/apps /opt/swe-gui/bin /opt/swe-gui/manuals/sasview /opt/swe-gui/materials
stage=$(mktemp -d "$build/stage.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
tar -xzf "$archive" -C "$stage"
test -f "$stage/opt/swe-gui/app/runtime/sas/__main__.py"
test -x "$stage/opt/swe-gui/app/python/cpython-3.12.11-linux-x86_64-gnu/bin/python3.12"
mv -- "$stage/opt/swe-gui/app" "$app"
ln -s "$app" "$legacy"
install -m 0755 "$software_dir/launcher.sh" /opt/swe-gui/bin/sasview
tar -xzf "$software_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/sasview
install -m 0644 "$sample" /opt/swe-gui/materials/scattering.txt

version=$(PYTHONPATH="$app/runtime" "$app/venv/bin/python" -c 'import sas; print(sas.__version__)')
if [[ "$version" != '6.2.0' ]]; then
    echo "Unexpected SasView version: $version" >&2
    exit 1
fi
python3 - "$app/install-receipt.json" "$pin" "$version" "$expected_hash" <<'PY'
import json
import sys
from datetime import datetime, timezone

path, pin, version, runtime_hash = sys.argv[1:]
receipt = {
    "app": "sasview", "build_result": "success", "source_commit": pin,
    "version": version, "runtime_archive_sha256": runtime_hash,
    "installed_at": datetime.now(timezone.utc).isoformat(),
    "installation": "/opt/swe-gui/apps/sasview",
}
with open(path, "w", encoding="utf-8") as stream:
    json.dump(receipt, stream, indent=2)
    stream.write("\n")
PY
