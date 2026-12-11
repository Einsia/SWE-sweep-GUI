#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$script_dir/assets/pinned-runtime.tar.gz"
archive_sha=9e90ecc9fa28f2713ebfd07c954ee5acf83c7f9806f69a25b653dd37d374ed1e
binary_sha=716ce9b03abbfefc0454040cc431e56804276c39993dc93387d7c0b642ac7e0e
source_commit=5382d8fcdf08ac2c833858370ac0176158e37ffe
app_root=/opt/swe-gui/apps/caja
compat_prefix=/opt/swe-gui/app
bin_root=/opt/swe-gui/bin
build_root=/var/lib/swe-gui/build/caja

[[ "$(id -u)" -eq 0 ]] || { echo 'Caja install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Caja runtime requires x86_64' >&2; exit 1; }
# shellcheck disable=SC1091
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Caja runtime requires Ubuntu 22.04' >&2; exit 1; }
[[ -f "$archive" ]] || { echo 'Pinned Caja runtime archive is missing' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

install -d -m 0700 -o root -g root "$build_root"
install -d -m 0755 -o root -g root "$app_root" "$bin_root"
if [[ -e "$compat_prefix" || -L "$compat_prefix" ]]; then
  [[ "$(readlink -f -- "$compat_prefix")" == "$app_root" ]] || {
    echo 'Original Caja build prefix belongs to another installation' >&2; exit 1;
  }
else
  ln -s "$app_root" "$compat_prefix"
fi

export DEBIAN_FRONTEND=noninteractive
/opt/swe-gui/bin/apt-build update
/opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  libgtk-3-0 libmate-desktop-2-17 libnotify4 libexempi8 libexif12 \
  libgail-3-0 gvfs gvfs-backends dconf-cli shared-mime-info \
  mate-desktop-common

work="$(mktemp -d "$build_root/stage.XXXXXXXX")"
trap 'rm -rf -- "$work"' EXIT
tar -xzf "$archive" -C "$work" --no-same-owner
[[ -x "$work/opt/swe-gui/app/bin/caja" ]] || {
  echo 'Pinned archive lacks Caja binary' >&2; exit 1;
}
printf '%s  %s\n' "$binary_sha" "$work/opt/swe-gui/app/bin/caja" | sha256sum --status --check -
cp -a "$work/opt/swe-gui/app/." "$app_root/"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/caja"
printf '%s  %s\n' "$binary_sha" "$app_root/bin/caja" | sha256sum --status --check -
ldd "$app_root/bin/caja" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  echo 'Caja has unresolved shared libraries; see private ldd.txt' >&2; exit 1
fi
version_output="$(DISPLAY=:0 XAUTHORITY=/run/user/1001/gdm/Xauthority \
  LD_LIBRARY_PATH="$app_root/lib" "$app_root/bin/caja" --version)"
[[ "$version_output" == 'MATE caja 1.29.1' ]] || {
  echo "Unexpected Caja version: $version_output" >&2; exit 1
}

python3 - "$app_root/install-receipt.json" "$app_root/bin/caja" "$source_commit" "$archive_sha" "$version_output" <<'PY'
import datetime
import hashlib
import json
from pathlib import Path
import sys

receipt_path, binary_path = map(Path, sys.argv[1:3])
receipt = {
    "app": "caja",
    "build_result": "success",
    "status": "installed",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "source_commit": sys.argv[3],
    "version": sys.argv[5],
    "runtime_archive_sha256": sys.argv[4],
    "binary_path": str(binary_path),
    "binary_sha256": hashlib.sha256(binary_path.read_bytes()).hexdigest(),
    "entrypoint": "/opt/swe-gui/bin/caja",
}
receipt_path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
receipt_path.chmod(0o644)
PY
