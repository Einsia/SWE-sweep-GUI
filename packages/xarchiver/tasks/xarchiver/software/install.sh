#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

software_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$software_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=f8f1251732689b1eac19eb92a99a70b0af8a54b3b7677e77f42be476e248f14e
binary_sha=80c74d799bcf307d8d11f7cde12c3448424d54f91bd10df665c0b7c622290300
source_commit=9ab29503a104d0f2ca07a5c7b8d9d8c8c43ce004
build_root=/var/lib/swe-gui/build/xarchiver
app_root=/opt/swe-gui/apps/xarchiver
bin_root=/opt/swe-gui/bin

[[ "$(id -u)" == 0 ]] || { echo 'Xarchiver install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Xarchiver bundle requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Xarchiver bundle requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --check --status
install -d -o root -g root -m 0700 "$build_root"

export DEBIAN_FRONTEND=noninteractive
[[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
/opt/swe-gui/bin/apt-build update
/opt/swe-gui/bin/apt-build install -y --no-install-recommends libgtk-3-0 libarchive13 libmagic1 libxfce4ui-2-0 \
  libthunarx-3-0 desktop-file-utils shared-mime-info p7zip-full unzip zip tar gzip bzip2 xz-utils \
  cpio rpm2cpio

stage="$(mktemp -d "$build_root/bundle.XXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
tar -xzf "$archive" -C "$stage" --no-same-owner --no-same-permissions
binary="$stage/opt/swe-gui/app/bin/xarchiver"
[[ -x "$binary" ]] || { echo 'Pinned Xarchiver executable missing from public runtime' >&2; exit 1; }
printf '%s  %s\n' "$binary_sha" "$binary" | sha256sum --check --status

install -d -o root -g root -m 0755 "$app_root" "$bin_root"
cp -a "$stage/opt/swe-gui/app/." "$app_root/"
chmod -R a+rX "$app_root"
install -o root -g root -m 0755 "$software_dir/launcher.sh" "$bin_root/xarchiver"
installed_sha="$(sha256sum "$app_root/bin/xarchiver" | cut -d' ' -f1)"
[[ "$installed_sha" == "$binary_sha" ]] || { echo 'Installed binary identity differs from tested build' >&2; exit 1; }
installed_version="$(runuser -u qa -- env DISPLAY=:0 XAUTHORITY=/run/user/1001/gdm/Xauthority "$app_root/bin/xarchiver" --version 2>&1 | head -n 1)"
[[ "$installed_version" == *0.5.4.26* ]] || { echo "Unexpected Xarchiver version: $installed_version" >&2; exit 1; }

python3 - "$app_root/install-receipt.json" "$source_commit" "$archive_sha" "$binary_sha" "$installed_version" <<'PY'
import json
from datetime import datetime, timezone
from pathlib import Path
import sys

path, commit, archive_sha, binary_sha, version = sys.argv[1:]
receipt = {
    "app": "xarchiver",
    "build_result": "success",
    "source_commit": commit,
    "version": version,
    "binary_path": "/opt/swe-gui/apps/xarchiver/bin/xarchiver",
    "binary_sha256": binary_sha,
    "runtime_archive_sha256": archive_sha,
    "build_identity": "selected public runtime from fixed-pin source build bundled build",
    "installed_at_utc": datetime.now(timezone.utc).isoformat(),
}
Path(path).write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
PY
chmod 0644 "$app_root/install-receipt.json"
