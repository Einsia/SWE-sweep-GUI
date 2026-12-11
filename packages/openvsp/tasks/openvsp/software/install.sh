#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/openvsp
app_root=/opt/swe-gui/apps/openvsp
bin_root=/opt/swe-gui/bin
manual_root=/opt/swe-gui/manuals/openvsp
archive="$script_dir/assets/fixed-runtime.tar.gz"
archive_sha=a9b867a1739987c7c0a14c3a9ee69d40474cfaa93fd102cd0145c34bb9374878
binary_sha=11b32ac19a8eaf13eff0cb1ca4176a80a7acf5aa860002a17b6fdc87c9f74c55
pin=a894bc009622e6bc67e5b4b82c2a22b22b7b221b
stage=""

cleanup_stage() {
  if [[ -n "$stage" && -d "$stage" ]]; then
    rm -rf -- "$stage"
  fi
}
trap cleanup_stage EXIT

[[ "$(id -u)" == 0 ]] || { echo 'OpenVSP install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'OpenVSP runtime requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'OpenVSP runtime requires Ubuntu 22.04' >&2; exit 1; }
[[ -f "$archive" && -f "$script_dir/manuals.tar.gz" ]] || { echo 'OpenVSP assets missing' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root" "$manual_root"
if [[ -e "$app_root/runtime" ]]; then
  printf '%s  %s\n' "$binary_sha" "$app_root/runtime/vsp" | sha256sum --status --check - || {
    echo 'An incompatible OpenVSP runtime is already installed' >&2; exit 1;
  }
else
  export DEBIAN_FRONTEND=noninteractive
  apt-get -o Dir::Etc::sourceparts=- update
  apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
    libfltk1.3 libfltk-gl1.3 libfltk-images1.3 libglew2.2 libxml2 \
    libgl1 libglu1-mesa libjpeg-turbo8 libpng16-16 libfontconfig1 \
    libgfortran5 libgomp1 libstdc++6 libx11-6
  stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
  (umask 022; tar --no-same-owner --no-same-permissions -xzf "$archive" -C "$stage")
  [[ -x "$stage/opt/swe-gui/app/vsp" ]] || { echo 'vsp binary missing from runtime' >&2; exit 1; }
  printf '%s  %s\n' "$binary_sha" "$stage/opt/swe-gui/app/vsp" | sha256sum --status --check -
  mv -- "$stage/opt/swe-gui/app" "$app_root/runtime"
fi

(umask 022; tar --no-same-owner --no-same-permissions -xzf "$script_dir/manuals.tar.gz" -C "$manual_root")
install -m 0755 "$script_dir/launcher.sh" "$bin_root/openvsp"
python3 - "$app_root/install-receipt.json" "$pin" "$binary_sha" "$archive_sha" <<'PY'
import datetime
import json
from pathlib import Path
import sys

path, pin, binary_sha, archive_sha = sys.argv[1:]
receipt = {
    "app": "openvsp",
    "build_result": "success",
    "source_commit": pin,
    "version": "3.53.0",
    "binary_path": "/opt/swe-gui/apps/openvsp/runtime/vsp",
    "binary_sha256": binary_sha,
    "runtime_archive_sha256": archive_sha,
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
Path(path).write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
PY
chmod 0644 "$app_root/install-receipt.json"
