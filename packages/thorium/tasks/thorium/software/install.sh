#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/thorium
build_root=/var/lib/swe-gui/build/thorium
bin_root=/opt/swe-gui/bin
bundle="$script_dir/assets/public-runtime-bundle.tar.gz"
bundle_sha=6c25a74152937b8d1d0bf4ca8af7a0d5115e14ece4e20cfa9fa194b3ad9ed5a3
binary_sha=c6bd294fa8d44e990ac1f9141f1fc31dfbeb41dc0c32041073b18663e6c938ca
pin=346f83fb8a3ff62f7f3bb26feeec496ac62fec8e

[[ "$(id -u)" == 0 ]] || { echo 'Thorium install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Thorium bundle requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Thorium bundle requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$bundle_sha" "$bundle" | sha256sum --check --status

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
if [[ ! -x "$app_root/runtime/thorium" ]] || ! printf '%s  %s\n' "$binary_sha" "$app_root/runtime/thorium" | sha256sum --check --status; then
  apt-get -o Dir::Etc::sourceparts=- update -qq
  DEBIAN_FRONTEND=noninteractive apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
    ca-certificates libgtk-3-0 libnss3 libnspr4 libasound2 libxss1 libgbm1 \
    libxkbcommon0 libatk-bridge2.0-0 libatspi2.0-0 libdrm2 \
    libxcomposite1 libxdamage1 libxrandr2 libxfixes3
  stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
  tar -xzf "$bundle" -C "$stage"
  [[ -x "$stage/opt/swe-gui/app/thorium" ]] || { echo 'Runtime executable missing' >&2; exit 1; }
  printf '%s  %s\n' "$binary_sha" "$stage/opt/swe-gui/app/thorium" | sha256sum --check --status
  install -d -m 0755 "$app_root/runtime"
  cp -a "$stage/opt/swe-gui/app/." "$app_root/runtime/"
  chmod -R a+rX "$app_root/runtime"
  rm -rf -- "$stage"
fi
printf '%s  %s\n' "$binary_sha" "$app_root/runtime/thorium" | sha256sum --check --status
install -m 0755 "$script_dir/launcher.sh" "$bin_root/thorium"
python3 - "$app_root/install-receipt.json" "$pin" "$bundle_sha" "$binary_sha" <<'PY'
import datetime
import json
import os
from pathlib import Path
import sys
import tempfile

path = Path(sys.argv[1])
receipt = {
    "app": "thorium", "build_result": "success", "source_commit": sys.argv[2],
    "version": "3.4.1-alpha.1", "runtime_archive_sha256": sys.argv[3],
    "binary_sha256": sys.argv[4], "binary_path": "/opt/swe-gui/apps/thorium/runtime/thorium",
    "entrypoint": "/opt/swe-gui/bin/thorium",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
with tempfile.NamedTemporaryFile("w", dir=path.parent, prefix=".receipt.", delete=False) as f:
    json.dump(receipt, f, indent=2)
    f.write("\n")
    temp = f.name
os.chmod(temp, 0o644)
os.replace(temp, path)
PY

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/thorium
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
