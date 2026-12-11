#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/ilastik
app_root=/opt/swe-gui/apps/ilastik
runtime_root=/opt/swe-gui/app
runtime_sha=ec41794d71fd65c802f1ceeb0e601f399bd65e07b0f1ab6f7c6e7b917031ccc4
bin_root=/opt/swe-gui/bin
manual_root=/opt/swe-gui/manuals/ilastik
material_root=/opt/swe-gui/materials/ilastik
compat_root="$app_root/compat"
pin=2edff03909280350d1f8810599a2c2049428c668
volumina_pin=15e9d32571a47a0f7438944d1f7f912db36a9658
source_sha=f9b02e0a0fc0676d8209042cc65f9490bf96c42f30ed89a0962747fbe51dda73
export PYTHONNOUSERSITE=1
export PYTHONPATH="$compat_root"

[[ "$(id -u)" == 0 ]] || { echo 'ilastik installer requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'ilastik installer requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'ilastik installer requires Ubuntu 22.04' >&2; exit 1; }

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 /opt/swe-gui/apps "$bin_root" "$manual_root" "$material_root"
if [[ -x "$app_root/env/bin/python" && -x "$bin_root/ilastik" && -f "$app_root/install-receipt.json" ]]; then
  if python3 - "$app_root/install-receipt.json" "$pin" "$runtime_sha" <<'PY'
import json, sys
from pathlib import Path
record = json.loads(Path(sys.argv[1]).read_text())
assert record["app"] == "ilastik" and record["build_result"] == "success"
assert record["source_commit"] == sys.argv[2]
assert record.get("install_mode") == "runtime-bundle"
assert record.get("runtime_archive_sha256") == sys.argv[3]
PY
  then
    "$app_root/env/bin/python" -c 'import ilastik, lazyflow, volumina, vigra, yapsy, hytra.pluginsystem'
    exit 0
  fi
fi

printf '%s  %s\n' "$runtime_sha" "$script_dir/assets/runtime-bundle.tar.gz" | sha256sum -c -
printf 'da836dd6356fb8482746c4841177aeaa0a71fd16d77d939d3921e31d5311c701  %s\n' "$script_dir/assets/conda-lock-linux-64.json" | sha256sum -c -
printf 'e599885d91319cc51280868ef8e2ca75747dea8e7e3077706bde38cc17ff971d  %s\n' "$script_dir/assets/conda-explicit-linux-64.txt" | sha256sum -c -
python3 - "$script_dir/assets/conda-lock-linux-64.json" "$script_dir/assets/conda-explicit-linux-64.txt" "$pin" <<'PY'
import json, sys
from pathlib import Path
lock = json.loads(Path(sys.argv[1]).read_text())
lines = Path(sys.argv[2]).read_text().splitlines()
assert lock["selected_commit"] == sys.argv[3]
assert lines[0] == "@EXPLICIT"
assert lock["package_count"] == len(lock["packages"]) == len(lines) - 1
assert lines[1:] == [item["url"] + "#" + item["md5"] for item in lock["packages"]]
PY

export DEBIAN_FRONTEND=noninteractive
apt-get -o Dir::Etc::sourceparts=- update
apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  ca-certificates xdotool imagemagick tesseract-ocr \
  libgl1 libegl1 libxkbcommon-x11-0 libxcb-xinerama0 libxcb-cursor0 \
  libxcomposite1 libxi6 libxtst6 libglib2.0-0

# Preserve the exact conda prefix and application bytes used in the QA environment.
[[ ! -e "$runtime_root" && ! -L "$runtime_root" ]] || { echo 'Runtime destination already exists; use a fresh guest' >&2; exit 1; }
[[ ! -e "$app_root" && ! -L "$app_root" ]] || { echo 'Application destination already exists' >&2; exit 1; }
tar -xzf "$script_dir/assets/runtime-bundle.tar.gz" -C / --no-same-owner --no-same-permissions opt/swe-gui/app
ln -s "$runtime_root" "$app_root"
python="$app_root/env/bin/python"
pip="$app_root/env/bin/pip"
install -d -m 0755 "$compat_root"
printf '%s  %s\n' 'd9227a80498fde144499807283f9b662c209f63086dfb1ee7e9be7c3530e2694' "$script_dir/assets/hytra-0.1.1-py3-none-any.whl" | sha256sum -c -
"$pip" install --disable-pip-version-check --no-deps --no-cache-dir --target "$compat_root" yapsy==1.12.2
"$pip" install --disable-pip-version-check --no-deps --no-index --no-cache-dir --target "$compat_root" "$script_dir/assets/hytra-0.1.1-py3-none-any.whl"
"$python" -c 'import ilastik, lazyflow, volumina, vigra, yapsy, hytra.pluginsystem; from ilastik.experimental.api import PixelClassificationPipeline'
printf '%s  %s\n' '05ae98f66a9ac2568facd178c8fef3ea02ab015eae14fa44afa1c7b74d2faf00' "$script_dir/assets/example-materials.tar.gz" | sha256sum -c -
tar -xzf "$script_dir/assets/example-materials.tar.gz" -C "$material_root" --no-same-owner --no-same-permissions
tar -xzf "$script_dir/manuals.tar.gz" -C "$manual_root"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/ilastik"
chown -R root:root "$runtime_root"
chmod -R u=rwX,go=rX "$runtime_root"
chmod -R a+rX "$app_root/env" "$compat_root" "$manual_root" "$material_root"

"$python" - "$app_root/install-receipt.json" "$pin" "$volumina_pin" "$source_sha" <<'PY'
from datetime import datetime, timezone
import json, subprocess, sys
from pathlib import Path
receipt, pin, volumina_pin, archive_sha = sys.argv[1:]
version = subprocess.check_output(['/opt/swe-gui/bin/ilastik', '--version'], text=True).strip()
record = {"app": "ilastik", "build_result": "success", "source_commit": pin,
          "version": version, "volumina_commit": volumina_pin,
          "source_archive_sha256": archive_sha,
          "install_mode": "runtime-bundle", "runtime_archive_sha256": "ec41794d71fd65c802f1ceeb0e601f399bd65e07b0f1ab6f7c6e7b917031ccc4",
          "hytra_runtime_wheel_sha256": "d9227a80498fde144499807283f9b662c209f63086dfb1ee7e9be7c3530e2694",
          "dependency_lock": "conda-lock-linux-64.json",
          "installed_at_utc": datetime.now(timezone.utc).isoformat()}
Path(receipt).write_text(json.dumps(record, indent=2) + '\n')
PY
chmod 0644 "$app_root/install-receipt.json"
printf 'Installed ilastik %s at %s\n' "$(/opt/swe-gui/bin/ilastik --version)" "$pin"
