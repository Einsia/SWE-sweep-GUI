#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/mousepad
app_root=/opt/swe-gui/apps/mousepad
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=1fedcd1ff94729951815ebee51df5838e40617f6efc9df1d7fffd20df22f708c
binary_sha=0626540176d582d321fec00f90132302e56d5b7a5092c3a538eacaa7e8793430
source_commit=a42ae98d10a0d26bdaff6481ac143e32784445b7

[[ "$(id -u)" == 0 ]] || { echo 'Mousepad install requires root' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 && "$(uname -m)" == x86_64 ]] || {
  echo 'Mousepad package requires Ubuntu 22.04 x86_64' >&2; exit 1;
}
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"

# The archived binary matches the historical fixed-pin build receipt.
[[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
/opt/swe-gui/bin/apt-build update -qq
DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  libgtk-3-0 libgtksourceview-4-0 libgspell-1-2 libpolkit-gobject-1-0 \
  libxfce4ui-2-0 libxfconf-0-3

work="$(mktemp -d "$build_root/work.XXXXXXXX")"
trap 'rm -rf -- "$work"' EXIT
tar -xzf "$archive" -C "$work" --no-same-owner --no-same-permissions
test -x "$work/opt/swe-gui/app/bin/mousepad"
printf '%s  %s\n' "$binary_sha" "$work/opt/swe-gui/app/bin/mousepad" | sha256sum --status --check -
cp -a "$work/opt/swe-gui/app/." "$app_root/"
chmod -R a+rX "$app_root"
# The pinned binary embeds this original Meson prefix for schemas and plugins.
compiled_prefix=/opt/swe-gui/app
if [[ -e "$compiled_prefix" || -L "$compiled_prefix" ]]; then
  [[ "$(readlink -f -- "$compiled_prefix")" == "$app_root" ]] || {
    echo "Unexpected path at compiled Mousepad prefix: $compiled_prefix" >&2
    exit 1
  }
else
  ln -s -- "$app_root" "$compiled_prefix"
fi
install -m 0755 "$script_dir/launcher.sh" "$bin_root/mousepad"
LD_LIBRARY_PATH="$app_root/lib/x86_64-linux-gnu" ldd "$app_root/bin/mousepad" > "$build_root/ldd.txt"
LD_LIBRARY_PATH="$app_root/lib/x86_64-linux-gnu" ldd \
  "$app_root/lib/x86_64-linux-gnu/libmousepad.so.0" >> "$build_root/ldd.txt"
! grep -q 'not found' "$build_root/ldd.txt"
printf '%s  %s\n' "$binary_sha" "$app_root/bin/mousepad" | sha256sum --status --check -
dpkg-query -W > "$build_root/packages.tsv"
observed_version="$(LD_LIBRARY_PATH="$app_root/lib/x86_64-linux-gnu" "$app_root/bin/mousepad" --version)"
[[ "$observed_version" == *'0.7.0-dev-a42ae98'* ]] || {
  echo "Installed Mousepad version does not match fixed pin: $observed_version" >&2
  exit 1
}

python3 - "$app_root/install-receipt.json" "$build_root/packages.tsv" "$observed_version" <<'PY'
import datetime
import json
import pathlib
import sys

receipt = {
    "app": "mousepad",
    "build_result": "success",
    "status": "installed",
    "source_commit": "a42ae98d10a0d26bdaff6481ac143e32784445b7",
    "version": sys.argv[3].splitlines()[0],
    "build_identity": "historical fixed-pin source build bundled build",
    "runtime_archive_sha256": "1fedcd1ff94729951815ebee51df5838e40617f6efc9df1d7fffd20df22f708c",
    "binary_sha256": "0626540176d582d321fec00f90132302e56d5b7a5092c3a538eacaa7e8793430",
    "dependency_manifest": str(pathlib.Path(sys.argv[2])),
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "entrypoint": "/opt/swe-gui/bin/mousepad",
}
pathlib.Path(sys.argv[1]).write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
PY
