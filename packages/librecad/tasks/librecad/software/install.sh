#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

software_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$software_dir/assets/public-runtime-bundle.tar.gz"
app_root=/opt/swe-gui/apps/librecad
build_root=/var/lib/swe-gui/build/librecad
bin_root=/opt/swe-gui/bin
pin=6d898caa77547ea03f49af5e0f5dced0811280bd
archive_sha=105d0555ec663c0590f3fb646695e3a4cd95a7397a26250f34ef6f57a8aabc7e
binary_sha=69ec0ae828981a8ebde5e3c16114e3bd3bb4f61d8b13760d426daded8b98d2bc

[[ "$(id -u)" == 0 ]] || { echo 'LibreCAD install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum -c -
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
[[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
/opt/swe-gui/bin/apt-build update
/opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  libgl1 libopengl0 libxkbcommon-x11-0 libxcb-cursor0 libxcb-icccm4 \
  libxcb-image0 libxcb-keysyms1 libxcb-render-util0 libxcb-shape0 libxcb-util1 \
  libxcb-xkb1 libxcb-xinerama0 libfreetype6 libfontconfig1 libdbus-1-3
tar -xzf "$archive" -C "$app_root" --strip-components=3
printf '%s  %s\n' "$binary_sha" "$app_root/bin/librecad" | sha256sum -c -
install -o root -g root -m 0755 "$software_dir/launcher.sh" "$bin_root/librecad"
python3 - "$app_root/install-receipt.json" "$pin" "$binary_sha" "$archive_sha" <<'PY'
import json
import sys
from datetime import datetime, timezone
from pathlib import Path

path = Path(sys.argv[1])
path.write_text(json.dumps({
    "app": "librecad", "build_result": "success", "source_commit": sys.argv[2],
    "version": "2.2.2.6-alpha", "binary_sha256": sys.argv[3],
    "runtime_archive_sha256": sys.argv[4], "bundled_qt": "6.7.2",
    "installed_at": datetime.now(timezone.utc).isoformat(),
}, indent=2) + "\n")
path.chmod(0o644)
PY
