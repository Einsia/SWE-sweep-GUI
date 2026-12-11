#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/vcvrack
app_root=/opt/swe-gui/apps/vcvrack
bin_root=/opt/swe-gui/bin
pin=0a805b5399ffaa825cebcebf8e0d99e70d1c4042
archive_sha=4950774193179181eb12ba99c657608e75dcf408c441c3a52dd482e3317bbb11
binary_sha=19e6ff34c0b74317142971878e3c750267222fe74b4e2c8414b517953e473238
plugin_sha=e1e970fd10c4f217293553daa1177616348d5af25ce27f313de9ce4d79dcd9d5
stage=
cleanup_stage() {
  if [[ -n "$stage" && -d "$stage" ]]; then
    rm -rf -- "$stage"
  fi
}
trap cleanup_stage EXIT

[[ "$(id -u)" == 0 ]] || { echo 'VCV Rack install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'VCV Rack install requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'VCV Rack install requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$script_dir/assets/runtime-bundle.tar.gz" | sha256sum --status --check -
printf '%s  %s\n' 62a6159575914ba0b9bcb2aae3c27415b6c5192f7c49db723cd9c732486df753 "$script_dir/assets/fundamental-runtime.tar.gz" | sha256sum --status --check -
printf '%s  %s\n' 2d8432554b1ece0f7681c403980c33c9528570528dbca42c915866d2e109a0b1 "$script_dir/assets/garden.vcv" | sha256sum --status --check -

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
if [[ ! -x "$app_root/Rack" ]] || ! printf '%s  %s\n' "$binary_sha" "$app_root/Rack" | sha256sum --status --check -; then
  [[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
  DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build update -qq
  DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build install -y --no-install-recommends \
    libasound2 libjack-jackd2-0 libpulse0 libudev1 libgl1 libx11-6 \
    libxrandr2 libxi6 libxinerama1 libxcursor1 libgtk-3-0 zenity
  stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
  tar -xzf "$script_dir/assets/runtime-bundle.tar.gz" -C "$stage" --no-same-owner
  [[ -x "$stage/opt/swe-gui/app/rack/Rack" ]]
  printf '%s  %s\n' "$binary_sha" "$stage/opt/swe-gui/app/rack/Rack" | sha256sum --status --check -
  cp -a "$stage/opt/swe-gui/app/rack/." "$app_root/"
  chmod -R a+rX "$app_root"
fi

printf '%s  %s\n' "$binary_sha" "$app_root/Rack" | sha256sum --status --check -
[[ "$(tar -xOzf "$script_dir/assets/fundamental-runtime.tar.gz" plugin.so | sha256sum | cut -d ' ' -f 1)" == "$plugin_sha" ]]
install -m 0644 "$script_dir/assets/fundamental-runtime.tar.gz" "$app_root/fundamental-runtime.tar.gz"
install -m 0644 "$script_dir/assets/garden.vcv" "$app_root/garden.vcv"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/vcvrack"
ldd "$app_root/Rack" > "$build_root/ldd.txt"
! grep -q 'not found' "$build_root/ldd.txt"

python3 - "$app_root/install-receipt.json" "$pin" "$binary_sha" "$archive_sha" <<'PY'
from datetime import datetime, timezone
import json
from pathlib import Path
import sys
path = Path(sys.argv[1])
receipt = {
    "app": "vcvrack", "build_result": "success", "source_commit": sys.argv[2],
    "version": "2.6.4-21-g0a805b53", "binary_sha256": sys.argv[3],
    "runtime_bundle_sha256": sys.argv[4], "binary_path": "/opt/swe-gui/apps/vcvrack/Rack",
    "entrypoint": "/opt/swe-gui/bin/vcvrack",
    "installed_at_utc": datetime.now(timezone.utc).isoformat(),
    "build_identity_note": "Frozen binary from the fixed-pin GUI-passed build receipt; this installer does not rebuild source."
}
path.write_text(json.dumps(receipt, indent=2) + "\n")
path.chmod(0o644)
PY
