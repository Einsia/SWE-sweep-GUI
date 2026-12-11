#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app=openscad
pin=bf28796bd10dfef69026e6e5c79fe7b993d531b1
archive_sha=a5acae2c83100bd7be212becf483366a4b4bc2617b0da4544b54f1023ce66752
binary_sha=45cfa342376042a0278a9b5b881d2e2f6f7e108fad4f41f2d67f8305701d2f33
archive="$script_dir/assets/runtime-bundle.tar.gz"
build_root=/var/lib/swe-gui/build/openscad
app_root=/opt/swe-gui/apps/openscad
bin_root=/opt/swe-gui/bin

die() { printf 'OpenSCAD install: %s\n' "$*" >&2; exit 1; }
[[ "$(id -u)" == 0 ]] || die 'root required'
[[ "$(uname -m)" == x86_64 ]] || die 'x86_64 required'
# shellcheck disable=SC1091
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || die 'Ubuntu 22.04 required'
[[ -f "$archive" ]] || die 'fixed runtime bundle missing'
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check - || die 'runtime archive hash mismatch'

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
if [[ ! -x "$app_root/bin/openscad" ]] || ! printf '%s  %s\n' "$binary_sha" "$app_root/bin/openscad" | sha256sum --status --check -; then
  apt_tool=apt-get
  [[ ! -x /opt/swe-gui/bin/apt-build ]] || apt_tool=/opt/swe-gui/bin/apt-build
  DEBIAN_FRONTEND=noninteractive "$apt_tool" update
  DEBIAN_FRONTEND=noninteractive "$apt_tool" install -y --no-install-recommends \
    libqt5core5a libqt5gui5 libqt5widgets5 libqt5opengl5 libqt5svg5 libqt5network5 \
    libqt5printsupport5 libqt5concurrent5 libqt5multimedia5 libqt5dbus5 \
    libqscintilla2-qt5-15 libopencsg1 \
    libglew2.2 libboost-filesystem1.74.0 libboost-program-options1.74.0 \
    libboost-regex1.74.0 \
    libboost-thread1.74.0 libtbb12 libgmp10 libmpfr6 libzip4 \
    libfontconfig1 libfreetype6 libharfbuzz0b libglib2.0-0 libglu1-mesa \
    libcairo2 libssl3 libopengl0 libglx0 libegl1 libx11-6 \
    lib3mf1 libdouble-conversion3 libxml2
  stage="$(mktemp -d "$build_root/extract.XXXXXXXX")"
  tar -xzf "$archive" -C "$stage" --no-same-owner
  [[ -x "$stage/opt/swe-gui/app/bin/openscad" ]] || die 'bundle has no OpenSCAD executable'
  printf '%s  %s\n' "$binary_sha" "$stage/opt/swe-gui/app/bin/openscad" | sha256sum --status --check - || die 'bundle binary hash mismatch'
  cp -a "$stage/opt/swe-gui/app/." "$app_root/"
  rm -rf -- "$stage"
fi

install -m 0755 "$script_dir/launcher.sh" "$bin_root/openscad"
printf '%s  %s\n' "$binary_sha" "$app_root/bin/openscad" | sha256sum --status --check - || die 'installed binary hash mismatch'
ldd "$app_root/bin/openscad" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then die 'unresolved shared library; see private ldd.txt'; fi
version="$($bin_root/openscad --version 2>&1 | head -n 1)"
[[ "$version" == *2026.11.17* ]] || die "unexpected version: $version"

python3 - "$app_root/install-receipt.json" "$version" "$binary_sha" "$archive_sha" "$pin" <<'PY'
import datetime
import json
from pathlib import Path
import sys

path = Path(sys.argv[1])
receipt = {
    "app": "openscad",
    "build_result": "success",
    "source_commit": sys.argv[5],
    "version": sys.argv[2],
    "binary_path": "/opt/swe-gui/apps/openscad/bin/openscad",
    "binary_sha256": sys.argv[3],
    "runtime_archive_sha256": sys.argv[4],
    "entrypoint": "/opt/swe-gui/bin/openscad",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
path.write_text(json.dumps(receipt, indent=2) + "\n")
path.chmod(0o644)
PY
printf 'OpenSCAD installed at %s, %s\n' "$pin" "$version"
