#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=182e8bcd3dd6ef31d33342bd6a49f11c11f3b9bcba0810f5af94ed6cd58f5e43
binary_sha=6e5e763b7e3407f28777b1908abc01f4afdd20d890c3372a95d705a9996a29bd
pin=361ea79b2faf8b33db85214c333c66d6591aa678
build_root=/var/lib/swe-gui/build/litexl
app_root=/opt/swe-gui/apps/litexl
launcher=/opt/swe-gui/bin/litexl

[[ "$(id -u)" == 0 ]] || { echo 'Lite XL install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Lite XL archive requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Lite XL archive requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
[[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
/opt/swe-gui/bin/apt-build update -qq
DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build install -y --no-install-recommends libfreetype6 libpcre2-8-0
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 /opt/swe-gui/apps /opt/swe-gui/bin

if [[ ! -x "$app_root/bin/lite-xl" ]]; then
  [[ ! -e "$app_root" ]] || { echo 'Existing Lite XL directory has no usable binary' >&2; exit 1; }
  stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
  tar -xzf "$archive" -C "$stage" --no-same-owner
  [[ -x "$stage/opt/swe-gui/app/bin/lite-xl" ]] || { echo 'Archive lacks Lite XL binary' >&2; exit 1; }
  printf '%s  %s\n' "$binary_sha" "$stage/opt/swe-gui/app/bin/lite-xl" | sha256sum --status --check -
  mv "$stage/opt/swe-gui/app" "$app_root"
  rm -rf -- "$stage"
fi

printf '%s  %s\n' "$binary_sha" "$app_root/bin/lite-xl" | sha256sum --status --check -
if [[ -e /opt/swe-gui/app && ! /opt/swe-gui/app -ef "$app_root" ]]; then
  echo 'Compiled Lite XL data prefix /opt/swe-gui/app is occupied' >&2
  exit 1
fi
if [[ ! -e /opt/swe-gui/app ]]; then
  ln -s "$app_root" /opt/swe-gui/app
fi
install -m 0755 "$script_dir/launcher.sh" "$launcher"
chmod -R a+rX "$app_root"
ldd "$app_root/bin/lite-xl" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  echo 'Lite XL has unresolved dynamic libraries; inspect private ldd.txt' >&2
  exit 1
fi

python3 -B - "$app_root/install-receipt.json" "$pin" "$binary_sha" "$archive_sha" <<'PY'
import datetime
import json
from pathlib import Path
import sys

path = Path(sys.argv[1])
receipt = {
    "app": "litexl",
    "status": "installed",
    "build_result": "success",
    "source_commit": sys.argv[2],
    "software_commit": sys.argv[2],
    "version": "2.1.7 (git-361ea79b)",
    "binary_path": "/opt/swe-gui/apps/litexl/bin/lite-xl",
    "binary_sha256": sys.argv[3],
    "runtime_archive_sha256": sys.argv[4],
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
path.write_text(json.dumps(receipt, indent=2) + "\n")
path.chmod(0o644)
PY
echo "Lite XL installed at $pin"
