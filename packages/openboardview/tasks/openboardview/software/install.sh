#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/openboardview
app_root=/opt/swe-gui/apps/openboardview
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=3aeb6d2b8b280e772e1d44a8f9a3d96ce84c3e73b9ffa64c932fe6022df6a95c
binary_sha=4ee60b033550cf400f480676f2fc4c935176f2280f9f4020db135224c21e628a
source_commit=3bb464e879da454d12385f6bcb09f13787e9e39f

[[ "$(id -u)" == 0 ]] || { echo 'OpenBoardView install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'OpenBoardView build requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'OpenBoardView build requires Ubuntu 22.04' >&2; exit 1; }
[[ -f "$archive" ]] || { echo 'Fixed runtime archive missing' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root" /opt/swe-gui/manuals/openboardview

# The archived binary was built at the exact source pin and observed in the
# inherited desktop tests. Keep unpacking and identity checks in a private tree.
work="$(mktemp -d "$build_root/stage.XXXXXXXX")"
trap 'rm -rf -- "$work"' EXIT
tar -xzf "$archive" -C "$work"
printf '%s  %s\n' "$binary_sha" "$work/opt/swe-gui/app/bin/openboardview" | sha256sum --status --check -

export DEBIAN_FRONTEND=noninteractive
apt-get -o Dir::Etc::sourceparts=- update
apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  libstdc++6 libsdl2-2.0-0 libgtk-3-0 libglib2.0-0 libfontconfig1 libsqlite3-0 \
  libgl1 libglu1-mesa zlib1g libx11-6 evince

install -d -m 0755 "$app_root/runtime"
cp -a "$work/opt/swe-gui/app/." "$app_root/runtime/"
install -m 0644 "$script_dir/assets/ordinary.brd" "$app_root/ordinary.brd"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/openboardview"
tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/openboardview
chmod -R a+rX "$app_root/runtime" /opt/swe-gui/manuals/openboardview

printf '%s  %s\n' "$binary_sha" "$app_root/runtime/bin/openboardview" | sha256sum --status --check -
ldd "$app_root/runtime/bin/openboardview" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  echo "Unresolved library; see $build_root/ldd.txt" >&2
  exit 1
fi

python3 - "$app_root/install-receipt.json" "$archive_sha" "$binary_sha" "$source_commit" <<'PY'
import datetime
import json
from pathlib import Path
import sys

path = Path(sys.argv[1])
receipt = {
    "app": "openboardview",
    "build_result": "success",
    "source_commit": sys.argv[4],
    "version": "9.95.2",
    "binary_path": "/opt/swe-gui/apps/openboardview/runtime/bin/openboardview",
    "binary_sha256": sys.argv[3],
    "runtime_archive_sha256": sys.argv[2],
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "build_identity": "historical fixed-pin source build bundled build",
}
path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
path.chmod(0o644)
PY
