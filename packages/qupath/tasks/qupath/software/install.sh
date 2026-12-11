#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=69d5d81494d433da83c79167cabe3346e2c8e9be00775515b85ab434f509fd85
source_commit=4657a94c5e67054ef99901115ad66448047124df
build_root=/var/lib/swe-gui/build/qupath
app_root=/opt/swe-gui/apps/qupath
bin_root=/opt/swe-gui/bin

[[ "$(id -u)" == 0 ]] || { echo 'QuPath install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'QuPath runtime requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'QuPath runtime requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
[[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build update -qq
DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  libgtk-3-0 libasound2 libgl1 libxtst6 libxi6 libxrender1 python3

stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
tar -xzf "$archive" -C "$stage" --no-same-owner
runtime="$stage/opt/swe-gui/app"
[[ -x "$runtime/jdk/bin/java" && -x "$runtime/runtime/bin/QuPath" ]] || { echo 'Frozen QuPath runtime is incomplete' >&2; exit 1; }
printf '%s  %s\n' \
  '73501826f0b23306a9a45758db6f8d695d07b09207a0e18f1641a987522be90e' "$runtime/runtime/lib/qupath-0.8.0-SNAPSHOT.jar" \
  'ee9df2d7d35b101eca039dbd95cf1c009e6090dfeecaeed6bb05cfb827fa8f36' "$runtime/runtime/lib/qupath-gui-fx-0.8.0-SNAPSHOT.jar" \
  | sha256sum --status --check -
cp -a "$runtime/." "$app_root/"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/qupath"
install -m 0644 "$script_dir/assets/colors.png" "$app_root/colors.png"
chmod -R a+rX "$app_root/jdk" "$app_root/runtime" "$app_root/colors.png"

python3 - "$app_root/install-receipt.json" "$source_commit" "$archive_sha" <<'PY'
import datetime
import json
from pathlib import Path
import sys

path = Path(sys.argv[1])
record = {
    "app": "qupath",
    "build_result": "success",
    "status": "installed",
    "source_commit": sys.argv[2],
    "version": "0.8.0-SNAPSHOT",
    "runtime_archive_sha256": sys.argv[3],
    "runtime_origin": "bundled build",
    "qupath_jar_sha256": "73501826f0b23306a9a45758db6f8d695d07b09207a0e18f1641a987522be90e",
    "gui_jar_sha256": "ee9df2d7d35b101eca039dbd95cf1c009e6090dfeecaeed6bb05cfb827fa8f36",
    "entrypoint": "/opt/swe-gui/bin/qupath",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
path.write_text(json.dumps(record, indent=2) + "\n", encoding="utf-8")
PY
printf 'Installed QuPath %s at %s\n' '0.8.0-SNAPSHOT' "$source_commit"
