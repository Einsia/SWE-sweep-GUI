#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$script_dir/assets/pinned-runtime.tar.gz"
archive_sha=7c9da23774bdde8c5ab7b89c269e26d84c8babb669d0798b04160424f0e32aa9
binary_sha=65f4f7593745e69bce730eca5b00be52edf21e69e40c7c6bfa3f3613f311f8b9
pin=f364d007c20eef30fbac975e808f89a636f09a93
app_root=/opt/swe-gui/apps/shotcut
build_root=/var/lib/swe-gui/build/shotcut

[[ "$(id -u)" == 0 ]] || { echo 'Shotcut install requires root' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 && "$(uname -m)" == x86_64 ]] || {
  echo 'Shotcut runtime requires Ubuntu 22.04 x86_64' >&2; exit 1;
}
install -d -o root -g root -m 0700 "$build_root"
install -d -m 0755 "$app_root" /opt/swe-gui/bin
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
apt_ubuntu() {
  apt-get -o Dir::Etc::sourcelist=/etc/apt/sources.list -o Dir::Etc::sourceparts=- "$@"
}
apt_ubuntu update -qq
DEBIAN_FRONTEND=noninteractive apt_ubuntu install -y --no-install-recommends \
  libxcb-cursor0 libxcb-icccm4 libxcb-keysyms1 libxcb-xkb1 libxkbcommon-x11-0 \
  libegl1 libopengl0 libfftw3-double3 ffmpeg python3

if [[ ! -x "$app_root/runtime/bin/shotcut" ]] ||
   [[ "$(sha256sum "$app_root/runtime/bin/shotcut" | cut -d ' ' -f 1)" != "$binary_sha" ]]; then
  stage="$(mktemp -d "$build_root/runtime.XXXXXXXX")"
  tar -xzf "$archive" -C "$stage" --strip-components=3 opt/swe-gui/app/
  printf '%s  %s\n' "$binary_sha" "$stage/bin/shotcut" | sha256sum --status --check -
  if [[ -e "$app_root/runtime" ]]; then
    echo 'Existing Shotcut runtime differs from pinned package; manual review required' >&2
    exit 1
  fi
  mv "$stage" "$app_root/runtime"
fi
chmod -R a+rX "$app_root/runtime"

# The frozen build used /opt/swe-gui/app as its CMake prefix. Preserve that
# lookup while placing the actual runtime under the single-task app directory.
if [[ -e /opt/swe-gui/app && ! /opt/swe-gui/app -ef "$app_root/runtime" ]]; then
  echo 'Conflicting /opt/swe-gui/app installation' >&2
  exit 1
fi
[[ -e /opt/swe-gui/app ]] || ln -s apps/shotcut/runtime /opt/swe-gui/app
if [[ ! -e "$app_root/runtime/bin/ffmpeg" && ! -L "$app_root/runtime/bin/ffmpeg" ]]; then
  ln -s /usr/bin/ffmpeg "$app_root/runtime/bin/ffmpeg"
fi
[[ -x "$app_root/runtime/bin/ffmpeg" ]] || {
  echo 'Shotcut ffmpeg helper is unavailable' >&2
  exit 1
}
install -m 0755 "$script_dir/launcher.sh" /opt/swe-gui/bin/shotcut
install -m 0644 "$script_dir/assets/colors.png" "$app_root/colors.png"
install -m 0644 "$script_dir/assets/tone.wav" "$app_root/tone.wav"
runtime_libs="$app_root/runtime/lib:$app_root/runtime/qt/6.7.2/gcc_64/lib"
env LD_LIBRARY_PATH="$runtime_libs" ldd "$app_root/runtime/bin/shotcut" > "$build_root/ldd-shotcut.txt"
env LD_LIBRARY_PATH="$runtime_libs" ldd "$app_root/runtime/qt/6.7.2/gcc_64/plugins/platforms/libqxcb.so" > "$build_root/ldd-qxcb.txt"
if grep -q 'not found' "$build_root/ldd-shotcut.txt" "$build_root/ldd-qxcb.txt"; then
  echo 'Missing runtime library; see private ldd records' >&2
  exit 1
fi
python3 - "$app_root/install-receipt.json" "$pin" "$archive_sha" "$binary_sha" <<'PY'
from datetime import datetime, timezone
import json
from pathlib import Path
import sys
receipt, pin, archive, binary = sys.argv[1:]
data = {
    'app': 'shotcut', 'build_result': 'success', 'status': 'installed',
    'source_commit': pin, 'version': '26.11.17', 'qt_version': '6.7.2',
    'mlt_version': '7.36.0', 'runtime_archive_sha256': archive,
    'binary_sha256': binary, 'binary_path': '/opt/swe-gui/apps/shotcut/runtime/bin/shotcut',
    'entrypoint': '/opt/swe-gui/bin/shotcut',
    'build_origin': 'bundled build',
    'installed_at_utc': datetime.now(timezone.utc).isoformat(),
}
Path(receipt).write_text(json.dumps(data, indent=2) + '\n', encoding='utf-8')
PY
chmod 0644 "$app_root/install-receipt.json"
echo "Shotcut installed at $pin"

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/shotcut
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
