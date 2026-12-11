#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/gtkwave
build_root=/var/lib/swe-gui/build/gtkwave
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/fixed-runtime.tar.gz"
archive_sha=ed80a003c2becc33a00bd5c64e1b0f0530ff2b16a42de5f5b91f31dd78d4fd12
binary_sha=5da9abe88d6cf1ec7fefefedb814765c0c844a5e94b4a4f4d14aeeca0597f9ad
source_commit=06a0d4418d1706453b36396ca9340597e90cde18

die() { printf 'GTKWave install: %s\n' "$*" >&2; exit 1; }
[[ "$(id -u)" == 0 ]] || die 'run as root'
[[ "$(uname -m)" == x86_64 ]] || die 'requires x86_64'
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || die 'requires Ubuntu 22.04'
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --check --status - || die 'runtime archive differs from frozen build'
[[ -f "$script_dir/manuals.tar.gz" && -f "$script_dir/assets/sample.vcd" ]] || die 'manuals or sample input missing'

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root" /opt/swe-gui/materials /opt/swe-gui/manuals/gtkwave
if [[ -e /opt/swe-gui/app || -L /opt/swe-gui/app ]]; then
  [[ "$(readlink -f /opt/swe-gui/app)" == "$app_root" ]] || die 'compiled prefix path is occupied by another installation'
else
  ln -s "$app_root" /opt/swe-gui/app
fi

apt_ubuntu() {
  apt-get -o Dir::Etc::sourcelist=/etc/apt/sources.list -o Dir::Etc::sourceparts=- "$@"
}
apt_ubuntu update -qq
DEBIAN_FRONTEND=noninteractive apt_ubuntu install -y --no-install-recommends \
  libgtk-3-0 libgtk-4-1 libglib2.0-0 libgirepository-1.0-1 \
  libjson-glib-1.0-0 libjudydebian1 libbz2-1.0 \
  shared-mime-info ca-certificates python3

stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
cleanup_stage() {
  [[ "$stage" == "$build_root"/stage.* && -d "$stage" ]] && rm -rf -- "$stage"
}
trap cleanup_stage EXIT
tar -xzf "$archive" -C "$stage" --no-same-owner
source_tree="$stage/opt/swe-gui/app"
[[ -x "$source_tree/bin/gtkwave" ]] || die 'archive lacks GTKWave binary'
printf '%s  %s\n' "$binary_sha" "$source_tree/bin/gtkwave" | sha256sum --check --status - || die 'archived binary differs from tested build'
cp -a "$source_tree/." "$app_root/"
chmod -R a+rX "$app_root"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/gtkwave"
install -m 0644 "$script_dir/assets/sample.vcd" /opt/swe-gui/materials/sample.vcd
tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/gtkwave --no-same-owner

printf '%s  %s\n' "$binary_sha" "$app_root/bin/gtkwave" | sha256sum --check --status - || die 'installed binary differs from tested build'
LD_LIBRARY_PATH="$app_root/lib/x86_64-linux-gnu${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" ldd "$app_root/bin/gtkwave" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  die "unresolved runtime library; see $build_root/ldd.txt"
fi
python3 - "$app_root/install-receipt.json" "$binary_sha" "$archive_sha" "$source_commit" <<'PY'
from datetime import datetime, timezone
import json
from pathlib import Path
import sys

receipt = {
    "app": "gtkwave",
    "status": "installed",
    "build_result": "success",
    "source_commit": sys.argv[4],
    "version": "GTKWave Analyzer v4.0.0-prealpha (06a0d44)",
    "binary_path": "/opt/swe-gui/apps/gtkwave/bin/gtkwave",
    "binary_sha256": sys.argv[2],
    "runtime_archive_sha256": sys.argv[3],
    "build_attempt": "bundled build",
    "installed_at_utc": datetime.now(timezone.utc).isoformat(),
}
Path(sys.argv[1]).write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
PY
chmod 0644 "$app_root/install-receipt.json"
printf 'GTKWave installed at fixed commit %s\n' "$source_commit"

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/gtkwave
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
