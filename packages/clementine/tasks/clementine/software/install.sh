#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/clementine
build_root=/var/lib/swe-gui/build/clementine
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/fixed-runtime.tar.gz"
manuals_archive="$script_dir/manuals.tar.gz"
archive_sha=bace6b093b073dba75545420d6c2aabefde1d8658ce97036cf8aa298402b1435
binary_sha=44fc35f1355aa645dfccfbf7f69ab208fd7f3e1a94309d6af8f98f73b58d3fde
pin=d5c24df3bc6b00bf26741d8bccf2689fdafa2062

[[ "$(id -u)" == 0 ]] || { echo 'Clementine install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Clementine requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Clementine requires Ubuntu 22.04' >&2; exit 1; }
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
[[ -f "$manuals_archive" ]] || { echo 'Clementine manuals archive missing' >&2; exit 1; }
install -d -o root -g root -m 0755 "$app_root/manuals"
tar -xzf "$manuals_archive" -C "$app_root/manuals" --no-same-owner --no-same-permissions
chmod -R a+rX "$app_root/manuals"

write_receipt() {
  python3 - "$app_root/install-receipt.json" "$app_root/runtime/bin/clementine" "$archive_sha" "$pin" <<'PY'
from datetime import datetime, timezone
from hashlib import sha256
import json
from pathlib import Path
import sys

receipt, binary = (Path(arg) for arg in sys.argv[1:3])
data = {
    "app": "clementine",
    "build_result": "success",
    "source_commit": sys.argv[4],
    "version": "1.4.3-54.dev-gd5c24df3b",
    "build_identity": "accepted MED-049 public runtime; CMake Release, Ubuntu Qt 6.2.4, USE_SYSTEM_TAGLIB=OFF, visualisations disabled",
    "runtime_archive_sha256": sys.argv[3],
    "binary_path": str(binary),
    "binary_sha256": sha256(binary.read_bytes()).hexdigest(),
    "qt_version": "6.2.4",
    "installed_at": datetime.now(timezone.utc).isoformat(),
}
receipt.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
receipt.chmod(0o644)
PY
}

if [[ -x "$app_root/runtime/bin/clementine" && -x "$bin_root/clementine" ]] \
  && [[ "$(sha256sum "$app_root/runtime/bin/clementine" | cut -d' ' -f1)" == "$binary_sha" ]] \
  && "$bin_root/clementine" --version >/dev/null 2>&1; then
  write_receipt
  exit 0
fi

[[ -f "$archive" ]] || { echo 'Fixed runtime archive missing' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

export DEBIAN_FRONTEND=noninteractive
[[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
/opt/swe-gui/bin/apt-build update -qq > "$build_root/apt-update.log" 2>&1
/opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  python3 python3-pip python3-venv ca-certificates \
  libasound2 libpulse0 libsqlite3-0 libtag1v5 libchromaprint1 \
  libfftw3-double3 libprotobuf23 libboost-system1.74.0 \
  libgstreamer1.0-0 libgstreamer-plugins-base1.0-0 \
  gstreamer1.0-plugins-base gstreamer1.0-plugins-good \
  gstreamer1.0-alsa gstreamer1.0-pulseaudio \
  libqt6core6 libqt6core5compat6 libqt6gui6 libqt6widgets6 \
  libqt6xml6 libqt6sql6 libqt6dbus6 libqt6network6 libqt6concurrent6 qt6-qpa-plugins \
  libgl1 libglu1-mesa libxkbcommon-x11-0 libxcb-cursor0 \
  xdotool wmctrl scrot playerctl > "$build_root/apt-install.log" 2>&1
[[ "$(dpkg-query -W -f='${Version}' libqt6core6)" == 6.2.4* ]] || {
  echo 'Expected Ubuntu Qt 6.2.4 runtime' >&2
  exit 1
}

work="$(mktemp -d "$build_root/runtime.XXXXXXXX")"
tar -xzf "$archive" -C "$work"
install -d -m 0755 "$app_root/runtime"
cp -a "$work/opt/swe-gui/app/." "$app_root/runtime/"
[[ "$(sha256sum "$app_root/runtime/bin/clementine" | cut -d' ' -f1)" == "$binary_sha" ]] \
  || { echo 'Fixed Clementine binary hash mismatch' >&2; exit 1; }
install -m 0755 "$script_dir/launcher.sh" "$bin_root/clementine"
chmod -R a+rX "$app_root/runtime"
env LD_LIBRARY_PATH="$app_root/runtime/lib" \
  ldd "$app_root/runtime/bin/clementine" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  echo 'Clementine runtime libraries unresolved; see private ldd.txt' >&2
  exit 1
fi
"$bin_root/clementine" --version > "$build_root/version-smoke.txt" 2>&1 || {
  echo 'Clementine version smoke failed; see private version-smoke.txt' >&2
  exit 1
}
write_receipt
echo "Clementine installed at fixed commit $pin"
