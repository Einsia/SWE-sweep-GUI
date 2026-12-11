#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/handbrake
bin_root=/opt/swe-gui/bin
build_root=/var/lib/swe-gui/build/handbrake
archive="$script_dir/assets/runtime-bundle.tar.gz"
archive_sha=edf4d21ca9c4bf9bd91d4453a959b1626fe136fe9d74542cbc46bb8f87b55e55
pin=fcf9ddf49ede82f803d755cc5e2b039222d5d9ca
build_identity=20260109112720-fcf9ddf
gui_sha=b7fbaa5293082a95ca61c320e8d2820ec0c1cd15f7fce7d82118ab364acd2484
cli_sha=85329b5a11a188feb8bbc95a1f6e9c15a137b4271dd3b5ecdc24261ed08b21f3

[[ "$(id -u)" == 0 ]] || { echo 'HandBrake install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'HandBrake package requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'HandBrake package requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status -c -
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"

# The archive is the recorded fixed-pin source-build output.
[[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
/opt/swe-gui/bin/apt-build update -qq
DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  ffmpeg libgtk-4-1 libgtk-4-media-gstreamer libass9 libfontconfig1 libfreetype6 libfribidi0 \
  libharfbuzz0b libjansson4 libnuma1 libopus0 libvorbis0a libvorbisenc2 \
  libvpx7 libx264-163 libdvdread8 libturbojpeg libxml2 zlib1g \
  libbz2-1.0 libdrm2 liblzma5 libmp3lame0 libspeex1 libtheora0 \
  gstreamer1.0-libav gstreamer1.0-plugins-base gstreamer1.0-plugins-good

stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
tar -xzf "$archive" -C "$stage"
test -x "$stage/opt/swe-gui/app/bin/ghb"
test -x "$stage/opt/swe-gui/app/bin/HandBrakeCLI"
printf '%s  %s\n' "$gui_sha" "$stage/opt/swe-gui/app/bin/ghb" | sha256sum --status -c -
printf '%s  %s\n' "$cli_sha" "$stage/opt/swe-gui/app/bin/HandBrakeCLI" | sha256sum --status -c -
cp -a "$stage/opt/swe-gui/app/." "$app_root/"
if [[ -e /opt/swe-gui/app && ! /opt/swe-gui/app -ef "$app_root" ]]; then
  echo 'The build prefix /opt/swe-gui/app is occupied by another installation' >&2
  exit 1
fi
[[ -e /opt/swe-gui/app ]] || ln -s "$app_root" /opt/swe-gui/app
install -d -m 0755 "$app_root/assets"
install -m 0644 "$script_dir/assets/colors.png" "$app_root/assets/colors.png"
chmod -R a+rX "$app_root"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/handbrake"
ldd "$app_root/bin/ghb" > "$build_root/ghb-ldd.txt"
ldd "$app_root/bin/HandBrakeCLI" > "$build_root/cli-ldd.txt"
if grep -q 'not found' "$build_root/ghb-ldd.txt" "$build_root/cli-ldd.txt"; then
  echo 'HandBrake runtime has unresolved libraries; inspect private ldd records' >&2
  exit 1
fi
version_output="$("$app_root/bin/HandBrakeCLI" --version 2>&1)"
version="$(printf '%s\n' "$version_output" | grep -m1 -F "$build_identity")"
[[ "$version" == *"$build_identity"* ]] || {
  echo 'HandBrake runtime version does not match the fixed build' >&2
  exit 1
}
python3 - "$app_root/install-receipt.json" "$pin" "$archive_sha" "$gui_sha" "$cli_sha" "$version" "$build_identity" <<'PY'
import datetime
import json
from pathlib import Path
import sys

path, pin, archive, gui, cli, version, build_identity = sys.argv[1:]
receipt = {
    "app": "handbrake", "build_result": "success", "source_commit": pin,
    "version": version, "build_identity": build_identity,
    "runtime_archive_sha256": archive, "ghb_sha256": gui,
    "HandBrakeCLI_sha256": cli, "entrypoint": "/opt/swe-gui/bin/handbrake",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
Path(path).write_text(json.dumps(receipt, indent=2) + "\n")
PY
chmod 0644 "$app_root/install-receipt.json"
