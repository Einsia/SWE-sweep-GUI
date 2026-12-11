#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/qtractor
fixed_root=/opt/swe-gui/app
app_root=/opt/swe-gui/apps/qtractor
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/runtime-bundle.tar.gz"
archive_sha=f42b90c446a7b7a13d262979e1337941d423cba4e22cb8cdaff72e9a1f7d1998
binary_sha=55b216839dd974e27e7505b2c4c030c0cc48b7eaa0dea2220cca23a147d8d24f
pin=257def3e4cf7d0a3a132514fb9f1ee46426b7683

[[ "$(id -u)" == 0 ]] || { echo 'Qtractor installer requires root' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 && "$(uname -m)" == x86_64 ]] || {
  echo 'Qtractor frozen runtime requires Ubuntu 22.04 x86_64' >&2; exit 1;
}
[[ -f "$archive" ]] || { echo 'Frozen runtime archive missing' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
[[ ! -e "$fixed_root" && ! -L "$fixed_root" ]] || { echo 'Frozen prefix already exists' >&2; exit 1; }
[[ ! -e "$app_root" && ! -L "$app_root" ]] || { echo 'Qtractor app directory already exists' >&2; exit 1; }

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$fixed_root" "$app_root" "$bin_root"

[[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
/opt/swe-gui/bin/apt-build update -qq
DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  jackd2 libjack-jackd2-0 libasound2 libsndfile1 libvorbis0a libvorbisenc2 \
  libvorbisfile3 libogg0 libmad0 librubberband2 libsamplerate0 liblo7 \
  liblilv-0-0 libsuil-0-0 libgl1 libopengl0 libegl1 \
  libfontconfig1 libgssapi-krb5-2 libdbus-1-3 zlib1g libgtk-3-0 \
  libxcb1 libxcb-cursor0 \
  libxcb-icccm4 libxcb-image0 libxcb-keysyms1 libxcb-randr0 \
  libxcb-render0 libxcb-render-util0 libxcb-shape0 libxcb-shm0 \
  libxcb-sync1 libxcb-xfixes0 libxcb-xkb1 libxcb-xinerama0 \
  libx11-6 libx11-xcb1 libxkbcommon0 libxkbcommon-x11-0 libglib2.0-0

stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
# The verified archive was collected from the same fixed build as the QA binary.
tar -xzf "$archive" -C "$stage" --strip-components=3 opt/swe-gui/app
[[ -x "$stage/bin/qtractor" ]] || { echo 'Qtractor binary missing from runtime' >&2; exit 1; }
printf '%s  %s\n' "$binary_sha" "$stage/bin/qtractor" | sha256sum --status --check -
# The frozen binary embeds this prefix for its scanner and data files.
cp -a "$stage/." "$fixed_root/"
cp -al "$fixed_root/." "$app_root/"
chmod 0755 "$fixed_root" "$app_root"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/qtractor"
install -d -m 0755 /opt/swe-gui/manuals/qtractor
tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/qtractor

python3 - "$app_root/install-receipt.json" "$fixed_root/bin/qtractor" "$app_root/bin/qtractor" <<'PY'
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import sys

receipt_path, binary_path, mirror_binary_path = map(Path, sys.argv[1:])
actual = hashlib.sha256(binary_path.read_bytes()).hexdigest()
expected = "55b216839dd974e27e7505b2c4c030c0cc48b7eaa0dea2220cca23a147d8d24f"
if actual != expected:
    raise SystemExit("installed binary differs from fixed QA build")
if binary_path.stat().st_ino != mirror_binary_path.stat().st_ino or binary_path.stat().st_dev != mirror_binary_path.stat().st_dev:
    raise SystemExit("application mirror differs from the frozen binary")
receipt = {
    "app": "qtractor", "build_result": "success", "install_mode": "verified_frozen_runtime",
    "source_commit": "257def3e4cf7d0a3a132514fb9f1ee46426b7683",
    "version": "1.6.5", "qt_version": "6.7.2", "binary_sha256": actual,
    "compiled_prefix": "/opt/swe-gui/app", "app_directory": "/opt/swe-gui/apps/qtractor",
    "runtime_archive_sha256": "f42b90c446a7b7a13d262979e1337941d423cba4e22cb8cdaff72e9a1f7d1998",
    "installed_at_utc": datetime.now(timezone.utc).isoformat()
}
receipt_path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
receipt_path.chmod(0o644)
PY
