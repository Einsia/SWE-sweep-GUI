#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/dupeguru
app_root=/opt/swe-gui/apps/dupeguru
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=40c0e816dc4a247f3eb5e61d0d3ad9c69faead272099e02ce7a16176e174fae1
source_commit=70d956b4f8c26d2002663e871172b3697e52b2ba

[[ "$(id -u)" == 0 ]] || { echo 'dupeGuru installation requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'dupeGuru requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'dupeGuru requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root" /opt/swe-gui/manuals/dupeguru
work="$(mktemp -d "$build_root/work.XXXXXXXX")"
trap 'rm -rf -- "$work"' EXIT
tar -xzf "$archive" -C "$work"
[[ -d "$work/opt/swe-gui/app/runtime" ]] || { echo 'runtime missing from frozen archive' >&2; exit 1; }

[[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build update
DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  python3-venv python3-pyqt5 python3-pil qt5-image-formats-plugins libqt5gui5 libqt5widgets5 \
  libqt5svg5 libqt5multimedia5 libgl1 libxcb-xinerama0
python3 -m venv --system-site-packages "$app_root/venv"
"$app_root/venv/bin/pip" install --disable-pip-version-check --no-cache-dir \
  'distro==1.9.0' 'mutagen==1.47.0' 'polib==1.2.0' \
  'semantic-version==2.10.0' 'Send2Trash==1.8.3' 'xxhash==3.5.0'
chmod -R a+rX "$app_root/venv"
install -d -m 0755 "$app_root/runtime"
cp -a "$work/opt/swe-gui/app/runtime/." "$app_root/runtime/"
install -m 0644 "$script_dir/assets/run.py" "$app_root/run.py"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/dupeguru"
tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/dupeguru
install -d -m 0755 "$app_root/runtime/help/en"
install -m 0644 "$script_dir/assets/help-index.html" "$app_root/runtime/help/en/index.html"
chmod -R a+rX "$app_root/runtime" /opt/swe-gui/manuals/dupeguru

python3 - "$app_root/install-receipt.json" "$app_root/runtime" "$archive_sha" "$source_commit" <<'PY'
import hashlib
import json
from datetime import datetime, timezone
from pathlib import Path
import sys

receipt_path, runtime_path, archive_sha, source_commit = sys.argv[1:]
runtime = Path(runtime_path)
def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()
receipt = {
    "app": "dupeguru", "build_result": "success", "source_commit": source_commit,
    "version": "4.3.1", "installed_at_utc": datetime.now(timezone.utc).isoformat(),
    "runtime_archive_sha256": archive_sha,
    "core_init_sha256": digest(runtime / "core/__init__.py"),
    "qt_app_sha256": digest(runtime / "qt/app.py"),
    "run_py_sha256": digest(Path(receipt_path).parent / "run.py"),
}
Path(receipt_path).write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
PY
chmod 0644 "$app_root/install-receipt.json"
