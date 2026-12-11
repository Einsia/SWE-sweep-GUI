#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$script_dir/assets/runtime-bundle.tar.gz"
archive_sha=b0ce6cd1c1c29dad1b557e5afda570f1089333970f7634148ccff070823e9662
binary_sha=fabce870b96131fc8429cfc2cf694e547abe8f568f2e420768c45b66dc82ee25
pin=50f5d63f8a11d3800b09c33b9af6a7e89ee60793
app_root=/opt/swe-gui/apps/authpass
build_root=/var/lib/swe-gui/build/authpass
bin_root=/opt/swe-gui/bin

[[ "$(id -u)" == 0 ]] || { echo 'AuthPass install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'AuthPass archive requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'AuthPass archive requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"

# The archive is the source-built fixed-pin GUI bundle from the selected repair receipt.
# Keep extraction private until its binary identity is checked.
stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
tar -xzf "$archive" -C "$stage"
runtime="$stage/opt/swe-gui/app"
[[ -x "$runtime/authpass" && -d "$runtime/data/flutter_assets" ]]
printf '%s  %s\n' "$binary_sha" "$runtime/authpass" | sha256sum --status --check -

export DEBIAN_FRONTEND=noninteractive
apt-get -o Dir::Etc::sourceparts=- update
apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  ca-certificates libgtk-3-0 libkeybinder-3.0-0 libsecret-1-0 libglib2.0-0

install -d -m 0755 "$app_root/runtime"
cp -a "$runtime/." "$app_root/runtime/"
chmod -R a+rX "$app_root/runtime"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/authpass"
printf '%s  %s\n' "$binary_sha" "$app_root/runtime/authpass" | sha256sum --status --check -
ldd "$app_root/runtime/authpass" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  echo 'AuthPass has an unresolved shared library; see private ldd.txt' >&2
  exit 1
fi

python3 - "$app_root/install-receipt.json" "$pin" "$archive_sha" "$binary_sha" <<'PY'
from datetime import datetime, timezone
import json
from pathlib import Path
import sys

path = Path(sys.argv[1])
receipt = {
    "app": "authpass",
    "build_result": "success",
    "status": "installed",
    "source_commit": sys.argv[2],
    "software_commit": sys.argv[2],
    "version": "1.9.13+167",
    "runtime_archive_sha256": sys.argv[3],
    "binary_sha256": sys.argv[4],
    "binary_path": "/opt/swe-gui/apps/authpass/runtime/authpass",
    "entrypoint": "/opt/swe-gui/bin/authpass",
    "installed_at_utc": datetime.now(timezone.utc).isoformat(),
    "build_origin": "selected fixed-source repair runtime bundle; no guest rebuild",
}
path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
path.chmod(0o644)
PY
echo "AuthPass fixed bundle installed: $pin"
