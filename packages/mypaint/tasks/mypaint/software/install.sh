#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/mypaint
app_root=/opt/swe-gui/apps/mypaint
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=b2d0e2eb301761136b28bf2a676400aa9faa90e811c042ba3360b786b7670522
source_commit=e1c9305a0f98a43e2cb0de970beadd5e49346319
version=2.1.0-alpha+git.e1c9305

[[ "$(id -u)" == 0 ]] || { echo 'MyPaint install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'MyPaint runtime requires x86_64' >&2; exit 1; }
# shellcheck disable=SC1091
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'MyPaint runtime requires Ubuntu 22.04' >&2; exit 1; }
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$bin_root" "$app_root"
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

export DEBIAN_FRONTEND=noninteractive
apt_sources=(-o Dir::Etc::sourcelist=/etc/apt/sources.list -o Dir::Etc::sourceparts=-)
apt-get "${apt_sources[@]}" update
apt-get "${apt_sources[@]}" install -y --no-install-recommends python3 python3-gi python3-gi-cairo python3-cairo python3-numpy python3-pil python3-setuptools gir1.2-gtk-3.0 librsvg2-common mypaint-brushes libpng16-16 liblcms2-2 libjson-c5

work="$(mktemp -d "$build_root/stage.XXXXXXXX")"
install -d -m 0700 "$work/unpack"
tar -xzf "$archive" -C "$work/unpack" --no-same-owner --no-same-permissions
[[ -f "$work/unpack/opt/swe-gui/app/bin/mypaint" ]] || { echo 'Runtime entrypoint missing' >&2; exit 1; }
[[ -f "$work/unpack/opt/swe-gui/app/lib/mypaint/lib/_mypaintlib.cpython-310-x86_64-linux-gnu.so" ]] || { echo 'Pinned extension missing' >&2; exit 1; }
grep -Fq "MYPAINT_VERSION_CEREMONIAL='$version'" "$work/unpack/opt/swe-gui/app/bin/mypaint"
if [[ -e "$app_root/runtime" ]]; then
  echo 'Existing MyPaint runtime present; refusing to replace it' >&2
  exit 1
fi
mv "$work/unpack/opt/swe-gui/app" "$app_root/runtime"
chmod -R a+rX "$app_root/runtime"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/mypaint"
LD_LIBRARY_PATH="$app_root/runtime/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
  ldd "$app_root/runtime/lib/mypaint/lib/_mypaintlib.cpython-310-x86_64-linux-gnu.so" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  echo 'MyPaint runtime has unresolved shared libraries' >&2
  exit 1
fi

python3 - "$app_root/install-receipt.json" "$archive_sha" "$source_commit" "$version" <<'PY'
import datetime
import json
import os
from pathlib import Path
import sys
import tempfile

path = Path(sys.argv[1])
record = {
    "app": "mypaint", "build_result": "success", "source_commit": sys.argv[3],
    "version": sys.argv[4], "runtime_archive_sha256": sys.argv[2],
    "libmypaint_commit": "0303431e717c25ff55a8a984a608de41cab91b3e",
    "entrypoint": "/opt/swe-gui/bin/mypaint",
    "installed_at": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "build_identity": "bundled build",
}
fd, temp = tempfile.mkstemp(prefix=".install-receipt-", dir=path.parent)
with os.fdopen(fd, "w", encoding="utf-8") as stream:
    json.dump(record, stream, indent=2)
    stream.write("\n")
os.chmod(temp, 0o644)
os.replace(temp, path)
PY
rm -rf -- "$work"
echo "MyPaint installed from fixed runtime $source_commit"
