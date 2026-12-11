#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$script_dir/assets/marktext-runtime.tar.gz"
archive_sha=4a98c5774f16ddccb8d32023bc7ccf405a6bebd3f32c981b21e2266fb42513b8
binary_sha=c2448de6042e169427a62d1ae8b10c1c6356b2ca5b866f4d84d3f1795902402b
pin=7485a8cac7fb38879f966b78faf3cd6b80711471
build_root=/var/lib/swe-gui/build/marktext
app_root=/opt/swe-gui/apps/marktext
bin_root=/opt/swe-gui/bin

[[ "$(id -u)" == 0 ]] || { echo 'MarkText install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'MarkText requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'MarkText requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

apt_ubuntu() { apt-get -o Dir::Etc::sourcelist=/etc/apt/sources.list -o Dir::Etc::sourceparts=- "$@"; }
apt_ubuntu update -qq
DEBIAN_FRONTEND=noninteractive apt_ubuntu install -y --no-install-recommends \
  libgtk-3-0 libnss3 libnspr4 libasound2 libxss1 libgbm1 libxkbcommon0 \
  libatk-bridge2.0-0 libatspi2.0-0 libdrm2 libxcomposite1 libxdamage1 \
  libxrandr2 libxfixes3 libsecret-1-0 libx11-xcb1

install -d -o root -g root -m 0700 "$build_root"
work="$(mktemp -d "$build_root/extract.XXXXXXXX")"
tar -xzf "$archive" -C "$work" --no-same-owner --no-same-permissions
runtime="$work/opt/swe-gui/app"
[[ -x "$runtime/marktext" && -f "$runtime/resources/app.asar" ]] || {
  echo 'Frozen runtime is incomplete' >&2; exit 1;
}
printf '%s  %s\n' "$binary_sha" "$runtime/marktext" | sha256sum --status --check -
install -d -o root -g root -m 0755 "$app_root" "$bin_root" "$app_root/materials" "$app_root/runtime"
cp -a "$runtime/." "$app_root/runtime/"
chmod -R a+rX "$app_root/runtime"
install -m 0644 "$script_dir/assets/sample.md" "$app_root/materials/sample.md"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/marktext"
printf '%s  %s\n' "$binary_sha" "$app_root/runtime/marktext" | sha256sum --status --check -
ldd "$app_root/runtime/marktext" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  echo 'Missing MarkText runtime library; see private ldd.txt' >&2
  exit 1
fi
python3 - "$app_root/install-receipt.json" "$pin" "$archive_sha" "$binary_sha" <<'PY'
import datetime
import json
from pathlib import Path
import sys

receipt = {
    "app": "marktext",
    "build_result": "success",
    "version": "0.24.0-dev",
    "source_commit": sys.argv[2],
    "source_archive_sha256": sys.argv[3],
    "binary_sha256": sys.argv[4],
    "binary_path": "/opt/swe-gui/apps/marktext/runtime/marktext",
    "entrypoint": "/opt/swe-gui/bin/marktext",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "build_identity": "bundled build",
}
Path(sys.argv[1]).write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
PY
chmod 0644 "$app_root/install-receipt.json"
rm -rf -- "$work"
