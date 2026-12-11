#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/appflowy
app_root=/opt/swe-gui/apps/appflowy
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=47f5a39ea59c48828948aec15cbeeba963a8b89cdb6a25c6e2f2a679ee08e617
binary_sha=d62d5d11b02cb8e7f5f79dced783894bb956790faf8063c7a95a9f8043b0c76a
pin=8d0d968e9b37e35b17fb661fa8ed294a08de6d66

[[ "$(id -u)" == 0 ]] || { echo 'AppFlowy install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'AppFlowy requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'AppFlowy requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"

if [[ ! -x "$app_root/runtime/AppFlowy" ]] || \
   ! printf '%s  %s\n' "$binary_sha" "$app_root/runtime/AppFlowy" | sha256sum --status --check -; then
  work="$(mktemp -d "$build_root/install.XXXXXXXX")"
  tar -xzf "$archive" -C "$work"
  bundle="$work/opt/swe-gui/app"
  printf '%s  %s\n' "$binary_sha" "$bundle/AppFlowy" | sha256sum --status --check -
  install -d -o root -g root -m 0755 "$app_root/runtime"
  cp -a "$bundle/." "$app_root/runtime/"
fi

if ! dpkg-query -W -f='${Status}' libkeybinder-3.0-0:amd64 2>/dev/null | grep -qx 'install ok installed'; then
  /opt/swe-gui/bin/apt-build install -y --no-remove --no-install-recommends libkeybinder-3.0-0:amd64=0.3.2-1.1
fi
if ldd "$app_root/runtime/AppFlowy" | grep -q 'not found'; then
  echo 'AppFlowy runtime has unresolved shared libraries' >&2
  exit 1
fi

install -m 0755 "$script_dir/launcher.sh" "$bin_root/appflowy"
printf '%s  %s\n' "$binary_sha" "$app_root/runtime/AppFlowy" | sha256sum --status --check -
python3 - "$app_root/install-receipt.json" "$pin" "$archive_sha" "$binary_sha" <<'PY'
from datetime import datetime, timezone
import json
from pathlib import Path
import sys

path = Path(sys.argv[1])
receipt = {'app': 'appflowy', 'build_result': 'success', 'source_commit': sys.argv[2],
           'version': '0.9.4', 'build_attempt': 'bundled build',
           'runtime_archive_sha256': sys.argv[3], 'binary_sha256': sys.argv[4],
           'binary_path': '/opt/swe-gui/apps/appflowy/runtime/AppFlowy',
           'installed_at_utc': datetime.now(timezone.utc).isoformat()}
path.write_text(json.dumps(receipt, indent=2) + '\n')
path.chmod(0o644)
PY
chmod -R a+rX "$app_root/runtime"
echo "AppFlowy fixed build $pin installed"
