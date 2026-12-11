#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/logseq
app_root=/opt/swe-gui/apps/logseq
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=88cd832372ab869338e9da6a58146ba24964008b36ac9dbecef9cbd2574a0b60
binary_sha=2a331028d06f7a1db2db9e6dfffdf816af0bb3bb998223aa51365847b7ad8d77
pin=e25a41abd746f21337df34fb6e9dadecc4b790f4

[[ $(id -u) == 0 ]] || { echo 'Logseq install requires root' >&2; exit 1; }
[[ $(uname -m) == x86_64 ]] || { echo 'Logseq runtime requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 22.04 ]] || { echo 'Logseq runtime requires Ubuntu 22.04' >&2; exit 1; }
[[ -f $archive ]] || { echo 'Missing fixed runtime archive' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"

apt_sources=(-o Dir::Etc::sourcelist=sources.list -o Dir::Etc::sourceparts=-)
apt-get "${apt_sources[@]}" update -qq
DEBIAN_FRONTEND=noninteractive apt-get "${apt_sources[@]}" install -y --no-install-recommends \
  libgtk-3-0 libnss3 libnspr4 libasound2 libxss1 libgbm1 libxkbcommon0 \
  libatk-bridge2.0-0 libatspi2.0-0 libdrm2 libxcomposite1 libxdamage1 \
  libxrandr2 libxfixes3 libsecret-1-0 libnotify4

stage=$(mktemp -d "$build_root/stage.XXXXXXXX")
tar -xzf "$archive" -C "$stage"
test -x "$stage/opt/swe-gui/app/logseq"
printf '%s  %s\n' "$binary_sha" "$stage/opt/swe-gui/app/logseq" | sha256sum --status --check -
install -d -m 0755 "$app_root/runtime"
cp -a "$stage/opt/swe-gui/app/." "$app_root/runtime/"
chmod -R a+rX "$app_root/runtime"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/logseq"
ldd "$app_root/runtime/logseq" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  echo 'Logseq has unresolved shared libraries' >&2
  exit 1
fi
ELECTRON_RUN_AS_NODE=1 "$app_root/runtime/logseq" \
  "$app_root/runtime/resources/app.asar/js/logseq-cli.js" --version \
  > "$build_root/version.txt"
grep -q 'Revision: e25a41a' "$build_root/version.txt"
python3 - "$app_root/install-receipt.json" "$pin" "$archive_sha" "$binary_sha" <<'PY'
import datetime
import json
from pathlib import Path
import sys

path = Path(sys.argv[1])
receipt = {
    "app": "logseq", "build_result": "success", "source_commit": sys.argv[2],
    "version": "2.0.1", "runtime_archive_sha256": sys.argv[3],
    "binary_sha256": sys.argv[4], "build_kind": "verified public runtime from fixed source build",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "entrypoint": "/opt/swe-gui/bin/logseq",
}
path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
path.chmod(0o644)
PY
rm -rf -- "$stage"
