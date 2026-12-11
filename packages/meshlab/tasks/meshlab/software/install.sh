#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$script_dir/assets/meshlab-runtime-bundle.tar.gz"
build_root=/var/lib/swe-gui/build/meshlab
app_root=/opt/swe-gui/apps/meshlab
bin_root=/opt/swe-gui/bin
pin=af818f4ac74401eea19f1af7b8ad3ef315311033
archive_sha=373368156558fc842cfe6ca7f66bde1f93e25211f1bf0c6fa47f1d8585cfd2a5
binary_sha=fe2a4d23551c6f75ce7fdb8d96a7a0bdda69e098f0c066a38f67aab69d5371c6

[[ "$(id -u)" == 0 ]] || { echo 'MeshLab install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'MeshLab archive requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'MeshLab archive requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --check --status -

export DEBIAN_FRONTEND=noninteractive
ubuntu_sources=/opt/swe-gui/apt/meshlab-ubuntu.list
[[ -r /usr/share/keyrings/ubuntu-archive-keyring.gpg ]] || { echo 'Ubuntu archive keyring missing' >&2; exit 1; }
install -d -o root -g root -m 0755 /opt/swe-gui/apt
cat > "$ubuntu_sources" <<'APT'
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy-updates main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://security.ubuntu.com/ubuntu/ jammy-security main restricted universe multiverse
APT
chmod 0644 "$ubuntu_sources"
apt_ubuntu() { apt-get -o "Dir::Etc::sourcelist=$ubuntu_sources" -o Dir::Etc::sourceparts=- "$@"; }
apt_ubuntu update
apt_ubuntu install -y --no-install-recommends \
  ca-certificates libqt5core5a libqt5gui5 libqt5widgets5 libqt5svg5 \
  libqt5opengl5 libqt5xml5 libqt5network5 libqt5printsupport5 \
  libgl1 libglu1-mesa libgmp10 libmpfr6

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
tar -xzf "$archive" -C "$stage" --no-same-owner
[[ -x "$stage/opt/swe-gui/app/bin/meshlab" ]] || { echo 'Archive lacks MeshLab binary' >&2; exit 1; }
printf '%s  %s\n' "$binary_sha" "$stage/opt/swe-gui/app/bin/meshlab" | sha256sum --check --status -
cp -a "$stage/opt/swe-gui/app/." "$app_root/"
chmod -R a+rX "$app_root"
if [[ ! -e /opt/swe-gui/app && ! -L /opt/swe-gui/app ]]; then
  ln -s "$app_root" /opt/swe-gui/app
elif [[ ! -L /opt/swe-gui/app || "$(readlink -f /opt/swe-gui/app)" != "$app_root" ]]; then
  echo '/opt/swe-gui/app is occupied by an unrelated installation' >&2
  exit 1
fi
install -m 0755 "$script_dir/launcher.sh" "$bin_root/meshlab"
printf '%s  %s\n' "$binary_sha" "$app_root/bin/meshlab" | sha256sum --check --status -
LD_LIBRARY_PATH="$app_root/lib/meshlab" ldd "$app_root/bin/meshlab" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  echo "MeshLab has unresolved libraries; see $build_root/ldd.txt" >&2
  exit 1
fi

python3 - "$app_root/install-receipt.json" "$pin" "$archive_sha" "$binary_sha" <<'PY'
import datetime
import json
from pathlib import Path
import sys

receipt, pin, archive_sha, binary_sha = sys.argv[1:]
Path(receipt).write_text(json.dumps({
    "app": "meshlab",
    "build_result": "success",
    "source_commit": pin,
    "version": "2025.07",
    "build_identity": "bundled build",
    "runtime_archive_sha256": archive_sha,
    "binary_sha256": binary_sha,
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
}, indent=2) + "\n", encoding="utf-8")
PY
chmod 0644 "$app_root/install-receipt.json"
rm -rf -- "$stage"

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/meshlab
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
