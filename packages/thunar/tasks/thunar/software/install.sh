#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$script_dir/assets/runtime-bundle.tar.gz"
gui_archive="$script_dir/assets/ubuntu-gui-libs.tar.gz"
app_root=/opt/swe-gui/apps/thunar
bin_root=/opt/swe-gui/bin
build_root=/var/lib/swe-gui/build/thunar
archive_sha=2e169756f4a95439007c18831a4fc02394ef98c08a41667f566dcaea090d20ff
gui_archive_sha=883fa7882975dea9060cfdf70e26c0ef36595842afde7c18d4876c886120ef8f
binary_sha=52a7cc5f6e408b1c5a6a97abf270e82328905a6b244c79eacc1e4fc58d80ba13
source_commit=22054efea2d583c8101245169ca28275174d4986

[[ "$(id -u)" -eq 0 ]] || { echo 'Thunar install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Thunar runtime requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Thunar runtime requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
printf '%s  %s\n' "$gui_archive_sha" "$gui_archive" | sha256sum --status --check -

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
tar -xzf "$archive" -C "$app_root" --strip-components=3 opt/swe-gui/app
install -d -o root -g root -m 0755 "$app_root/deps/lib"
tar -xzf "$gui_archive" -C "$app_root/deps/lib"
printf '%s  %s\n' "$binary_sha" "$app_root/bin/thunar" | sha256sum --status --check -
install -m 0755 "$script_dir/launcher.sh" "$bin_root/thunar"

version="$(LD_LIBRARY_PATH="$app_root/lib:$app_root/deps/lib" "$app_root/bin/thunar" --version | head -n 1)"
python3 - "$app_root/install-receipt.json" "$source_commit" "$archive_sha" "$binary_sha" "$version" <<'PY'
import json
from datetime import datetime, timezone
from pathlib import Path
import sys

path = Path(sys.argv[1])
receipt = {
    "app": "thunar",
    "status": "installed",
    "build_result": "success",
    "source_commit": sys.argv[2],
    "runtime_archive_sha256": sys.argv[3],
    "gui_runtime_archive_sha256": "883fa7882975dea9060cfdf70e26c0ef36595842afde7c18d4876c886120ef8f",
    "source_runtime_archive_sha256": "6c9a20e53c72cce26368c120c2f28eb1b8c54f5e173f33fe1fd393cf9c8b09bf",
    "binary_sha256": sys.argv[4],
    "version": sys.argv[5],
    "binary_path": "/opt/swe-gui/apps/thunar/bin/thunar",
    "launcher_path": "/opt/swe-gui/bin/thunar",
    "build_origin": "bundled build",
    "installed_at_utc": datetime.now(timezone.utc).isoformat(),
}
path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
path.chmod(0o644)
PY
