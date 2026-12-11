#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

software_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$software_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=61ac1b32240ef8c69825a0ab8a5c4b8a4b8bbd670c200b11938cad4609bccfb4
binary_sha=04f778f411ef09baeb72b4d5a9d3b1f7daab3c341cc6677db3f1503770c7c396
zip_plugin_sha=6f9946924c9c34bb8c91125eb1166ac14db7740b2e428c17f5f9269704f0b1af
pin=9c6ba82b55005ef32f54080bd7f7173a69651aba
build_root=/var/lib/swe-gui/build/doublecmd
app_root=/opt/swe-gui/apps/doublecmd
bin_root=/opt/swe-gui/bin

[[ "$(id -u)" == 0 ]] || { echo 'Double Commander installer requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Expected x86_64 guest' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Expected Ubuntu 22.04 guest' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
printf '%s  %s\n' "$zip_plugin_sha" "$software_dir/assets/zip.wcx" | sha256sum --status --check -

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"

if [[ ! -x "$app_root/doublecmd" ]] || ! printf '%s  %s\n' "$binary_sha" "$app_root/doublecmd" | sha256sum --status --check -; then
  DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    libgtk2.0-0 libdbus-1-3 libxtst6 libx11-6 libglib2.0-0 \
    libpango-1.0-0 libcairo2 libgdk-pixbuf-2.0-0
  stage="$(mktemp -d "$build_root/install.XXXXXXXX")"
  trap 'rm -rf -- "$stage"' EXIT
  tar -xzf "$archive" -C "$stage"
  printf '%s  %s\n' "$binary_sha" "$stage/opt/swe-gui/app/doublecmd/doublecmd" | sha256sum --status --check -
  cp -a "$stage/opt/swe-gui/app/doublecmd/." "$app_root/"
  chmod -R a+rX "$app_root"
fi

# The accepted runtime omits optional WCX plugins; include the tested ZIP backend.
install -D -m 0644 "$software_dir/assets/zip.wcx" "$app_root/plugins/wcx/zip/zip.wcx"

install -m 0755 "$software_dir/launcher.sh" "$bin_root/doublecmd"
printf '%s  %s\n' "$binary_sha" "$app_root/doublecmd" | sha256sum --status --check -
ldd "$app_root/doublecmd" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  echo 'Unresolved Double Commander runtime libraries' >&2
  exit 1
fi

python3 - "$app_root/install-receipt.json" "$pin" "$archive_sha" "$binary_sha" "$zip_plugin_sha" <<'PY'
import datetime
import json
import os
from pathlib import Path
import sys
import tempfile

path = Path(sys.argv[1])
receipt = {
    "app": "doublecmd",
    "status": "installed",
    "build_result": "success",
    "source_commit": sys.argv[2],
    "version": "1.3.0~1",
    "widgetset": "gtk2",
    "build_attempt": "bundled build",
    "runtime_archive_sha256": sys.argv[3],
    "binary_path": "/opt/swe-gui/apps/doublecmd/doublecmd",
    "binary_sha256": sys.argv[4],
    "zip_wcx_sha256": sys.argv[5],
    "entrypoint": "/opt/swe-gui/bin/doublecmd",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
fd, temporary = tempfile.mkstemp(prefix=".install-receipt.", dir=path.parent)
try:
    with os.fdopen(fd, "w", encoding="utf-8") as stream:
        json.dump(receipt, stream, indent=2)
        stream.write("\n")
    os.chmod(temporary, 0o644)
    os.replace(temporary, path)
finally:
    if os.path.exists(temporary):
        os.unlink(temporary)
PY
