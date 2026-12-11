#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/tiled
app_root=/opt/swe-gui/apps/tiled
bin_root=/opt/swe-gui/bin
material_root=/opt/swe-gui/materials/tiled
archive="$script_dir/assets/frozen-runtime.tar.gz"
archive_sha=9bc1efe05338927fcbdbce8d12da087c2544032543658013dcad92abd7b750cb
binary_sha=7fcd0cb366fd6dec23da1fca6c64ef8f71c397350ffd5b6373a487d85da2fb54
source_commit=d29ff96287aefe024e8ee514fa878ad4dc98a2e8

die() { printf 'Tiled install: %s\n' "$*" >&2; exit 1; }
[[ "$(id -u)" == 0 ]] || die 'run as root'
[[ "$(uname -m)" == x86_64 ]] || die 'requires x86_64 Ubuntu'
# shellcheck disable=SC1091
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || die 'requires Ubuntu 22.04'
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check - \
  || die 'frozen runtime archive differs from the accepted build'

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 /opt/swe-gui/apps "$bin_root" "$material_root"
[[ ! -L "$app_root" ]] || die 'application path must not be a symlink'

if [[ ! -e "$app_root" ]]; then
  [[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
  /opt/swe-gui/bin/apt-build update -qq
  DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build install -y --no-install-recommends \
    libqt6core6 libqt6gui6 libqt6widgets6 libqt6network6 libqt6qml6 \
    libqt6concurrent6 libqt6dbus6 \
    libqt6quick6 libqt6svg6 libqt6opengl6 libqt6openglwidgets6 \
    libqt6printsupport6 libqt6xml6 qt6-qpa-plugins \
    libgl1 libopengl0 zlib1g libzstd1 libssl3 libdbus-1-3 libpython3.10
  stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
  trap 'rm -rf -- "$stage"' EXIT
  tar -xzf "$archive" -C "$stage"
  staged_bin="$stage/opt/swe-gui/app/bin/tiled"
  [[ -x "$staged_bin" ]] || die 'frozen archive has no Tiled executable'
  printf '%s  %s\n' "$binary_sha" "$staged_bin" | sha256sum --status --check - \
    || die 'frozen executable differs from the pinned build'
  mv -- "$stage/opt/swe-gui/app" "$app_root"
  chmod -R a+rX "$app_root"
fi

printf '%s  %s\n' "$binary_sha" "$app_root/bin/tiled" | sha256sum --status --check - \
  || die 'installed executable is not the pinned build'
install -m 0755 "$script_dir/launcher.sh" "$bin_root/tiled"
install -m 0644 "$script_dir/assets/garden.tmx" "$material_root/garden.tmx"
install -m 0644 "$script_dir/assets/tiles.png" "$material_root/tiles.png"
version_output="$(QT_QPA_PLATFORM=offscreen LD_LIBRARY_PATH="$app_root/lib" \
  "$app_root/bin/tiled" --version 2>&1)" || die 'installed binary could not report its version'
[[ "$version_output" == *"1.12.2"* ]] || die "unexpected installed version: $version_output"

python3 - "$app_root/install-receipt.json" "$source_commit" "$archive_sha" "$binary_sha" "$version_output" <<'PY'
import datetime
import json
import os
from pathlib import Path
import sys
import tempfile

destination = Path(sys.argv[1])
receipt = {
    "app": "tiled",
    "build_result": "success",
    "source_commit": sys.argv[2],
    "version": sys.argv[5].strip(),
    "version_basis": "installed pinned binary --version",
    "frozen_runtime_sha256": sys.argv[3],
    "binary_sha256": sys.argv[4],
    "binary_path": "/opt/swe-gui/apps/tiled/bin/tiled",
    "entrypoint": "/opt/swe-gui/bin/tiled",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
fd, temporary = tempfile.mkstemp(prefix=".install-receipt.", dir=destination.parent)
try:
    with os.fdopen(fd, "w", encoding="utf-8") as stream:
        json.dump(receipt, stream, indent=2)
        stream.write("\n")
    os.chmod(temporary, 0o644)
    os.replace(temporary, destination)
finally:
    if os.path.exists(temporary):
        os.unlink(temporary)
PY

printf 'Tiled installed: pin=%s binary_sha256=%s\n' "$source_commit" "$binary_sha"
