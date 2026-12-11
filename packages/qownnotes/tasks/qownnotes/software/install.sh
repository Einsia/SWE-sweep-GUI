#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/qownnotes
app_root=/opt/swe-gui/apps/qownnotes
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=785335507a8ae4420ca9acf0ec3f1de2242eabedb8211b31784a6899da905ef9
binary_sha=d3f684e6daa4fcd7affafad2cdf6fdf9b36a5a4b82cc5842ca48b1c098c51284
source_commit=a3e5effab39c776a22d39015c058e60cea710629

[[ "$(id -u)" == 0 ]] || { echo 'QOwnNotes install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'QOwnNotes requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || {
  echo 'QOwnNotes package requires Ubuntu 22.04' >&2; exit 1;
}
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

export DEBIAN_FRONTEND=noninteractive
apt_build=/opt/swe-gui/bin/apt-build
[[ -x "$apt_build" ]] || { echo 'QOwnNotes requires the guest apt-build helper' >&2; exit 1; }
"$apt_build" update -qq
"$apt_build" install -y --no-install-recommends \
  libqt5core5a libqt5dbus5 libqt5gui5 libqt5widgets5 libqt5printsupport5 \
  libqt5network5 libqt5sql5 \
  libqt5sql5-sqlite libqt5svg5 libqt5websockets5 libqt5x11extras5 \
  libqt5xml5 libqt5qml5 libqt5quick5 libaspell15 libssl3 libx11-6 \
  libxkbcommon-x11-0 libxcb-xinerama0 libgl1

install -d -o root -g root -m 0700 "$build_root"
stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
tar -xzf "$archive" -C "$stage" --no-same-owner
test -x "$stage/opt/swe-gui/app/bin/QOwnNotes"
printf '%s  %s\n' "$binary_sha" "$stage/opt/swe-gui/app/bin/QOwnNotes" \
  | sha256sum --status --check -
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
cp -a "$stage/opt/swe-gui/app/." "$app_root/"
install -d -o root -g root -m 0755 "$app_root/materials"
install -o root -g root -m 0644 "$script_dir/materials/notes.md" "$app_root/materials/notes.md"
chmod -R a+rX "$app_root"
install -o root -g root -m 0755 "$script_dir/launcher.sh" "$bin_root/qownnotes"
ldd "$app_root/bin/QOwnNotes" > "$build_root/ldd.txt"
! grep -q 'not found' "$build_root/ldd.txt"
printf '%s  %s\n' "$binary_sha" "$app_root/bin/QOwnNotes" \
  | sha256sum --status --check -

installed_at="$(date -u +%FT%TZ)"
python3 - "$app_root/install-receipt.json" "$source_commit" "$archive_sha" \
  "$binary_sha" "$installed_at" <<'PY'
import json
import os
from pathlib import Path
import sys
import tempfile

path = Path(sys.argv[1])
receipt = {
    "app": "qownnotes",
    "build_result": "success",
    "source_commit": sys.argv[2],
    "version": "26.10.14",
    "runtime_archive_sha256": sys.argv[3],
    "binary_sha256": sys.argv[4],
    "binary_path": "/opt/swe-gui/apps/qownnotes/bin/QOwnNotes",
    "installed_at_utc": sys.argv[5],
    "build_identity_basis": "fixed public runtime from passed bundled build",
}
fd, temp = tempfile.mkstemp(prefix=".install-receipt.", dir=path.parent)
try:
    with os.fdopen(fd, "w", encoding="utf-8") as out:
        json.dump(receipt, out, indent=2)
        out.write("\n")
    os.chmod(temp, 0o644)
    os.replace(temp, path)
finally:
    if os.path.exists(temp):
        os.unlink(temp)
PY
rm -rf -- "$stage"
