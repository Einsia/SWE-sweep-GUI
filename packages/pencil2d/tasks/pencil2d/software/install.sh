#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/pencil2d
app_root=/opt/swe-gui/apps/pencil2d
bin_root=/opt/swe-gui/bin
material_root=/opt/swe-gui/materials/pencil2d
pin=408563a37068daf7f1b4c6a9291daef039be8cb5
binary_sha=92e0e079595353a8a4f194d9e310a473a0fdd95f4df12b4b3b7987b228c291c6

[[ "$(id -u)" == 0 ]] || { echo 'Pencil2D install requires root' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 && "$(uname -m)" == x86_64 ]] || {
  echo 'Pencil2D frozen binary requires Ubuntu 22.04 x86_64' >&2; exit 1;
}
printf '%s  %s\n' "$binary_sha" "$script_dir/assets/pencil2d" | sha256sum --status --check -

install -d -o root -g root -m 0700 "$build_root"
/opt/swe-gui/bin/apt-build update -qq
DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  libqt5widgets5 libqt5multimedia5 libqt5multimedia5-plugins libqt5svg5 \
  libqt5xml5 libgl1 libpulse0 libsndfile1
install -d -o root -g root -m 0755 "$app_root/bin" "$bin_root" "$material_root"
install -o root -g root -m 0755 "$script_dir/assets/pencil2d" "$app_root/bin/pencil2d"
install -o root -g root -m 0755 "$script_dir/launcher.sh" "$bin_root/pencil2d"
for name in Colors.pclx colors.png tone.wav; do
  install -o root -g root -m 0644 "$script_dir/assets/$name" "$material_root/$name"
done
printf '%s  %s\n' "$binary_sha" "$app_root/bin/pencil2d" | sha256sum --status --check -
ldd "$app_root/bin/pencil2d" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  echo 'Pencil2D runtime dependency missing' >&2
  exit 1
fi
actual_version="$(QT_QPA_PLATFORM=offscreen "$app_root/bin/pencil2d" --version 2>"$build_root/version-stderr.log" | head -n 1)"
[[ "$actual_version" == Pencil2D* ]] || { echo 'Pencil2D version probe failed' >&2; exit 1; }
python3 - "$app_root/install-receipt.json" "$actual_version" "$binary_sha" "$pin" <<'PY'
import datetime
import json
import pathlib
import sys

path, version, digest, pin = sys.argv[1:]
record = {
    'app': 'pencil2d', 'build_result': 'success', 'status': 'installed',
    'source_commit': pin, 'version': version,
    'binary_path': '/opt/swe-gui/apps/pencil2d/bin/pencil2d',
    'binary_sha256': digest, 'build_identity': 'frozen public runtime binary from bundled build',
    'installed_at_utc': datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
pathlib.Path(path).write_text(json.dumps(record, indent=2) + '\n', encoding='utf-8')
PY
chmod 0644 "$app_root/install-receipt.json"
