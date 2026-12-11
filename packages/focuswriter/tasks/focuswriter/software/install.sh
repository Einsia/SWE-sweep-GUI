#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
private_root=/var/lib/swe-gui/build/focuswriter
app_root=/opt/swe-gui/apps/focuswriter
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/runtime-bundle.tar.gz"
archive_sha=6611d70993ee6353f627d3a4f146c7a9787167cc7f6dcff0eda22349835999be
binary_sha=22500327b14ce12218452eefc6f914bc489fc218f24487119d45cb2fe2f564ba
pin=a9c49541f93eaac6d3d6958aeb29b412c7523a32

[[ "$(id -u)" == 0 ]] || { echo 'FocusWriter install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'FocusWriter install requires x86_64' >&2; exit 1; }
# shellcheck disable=SC1091
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'FocusWriter install requires Ubuntu 22.04' >&2; exit 1; }
install -d -o root -g root -m 0700 "$private_root"
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
sources="$private_root/ubuntu.sources.list"
cp /etc/apt/sources.list "$sources"
printf 'deb http://hk.archive.ubuntu.com/ubuntu/ jammy-updates universe\n' >> "$sources"
chmod 0600 "$sources"

apt_ubuntu() {
  apt-get -o Dir::Etc::sourcelist="$sources" -o Dir::Etc::sourceparts=- "$@"
}
apt_ubuntu update -qq
DEBIAN_FRONTEND=noninteractive apt_ubuntu install -y --no-install-recommends \
  'libqt6core6=6.2.4+dfsg-2ubuntu1.1' \
  'libqt6gui6=6.2.4+dfsg-2ubuntu1.1' \
  'libqt6widgets6=6.2.4+dfsg-2ubuntu1.1' \
  'libqt6network6=6.2.4+dfsg-2ubuntu1.1' \
  'libqt6printsupport6=6.2.4+dfsg-2ubuntu1.1' \
  'libqt6multimedia6=6.2.4-1' \
  'qt6-qpa-plugins=6.2.4+dfsg-2ubuntu1.1' \
  'libhunspell-1.7-0=1.7.0-4build1' \
  'zlib1g=1:1.2.11.dfsg-2ubuntu9.2' \
  'libgl1=1.4.0-1'

stage="$(mktemp -d "$private_root/stage.XXXXXXXX")"
tar -xzf "$archive" -C "$stage" --no-same-owner --no-same-permissions
source_app="$stage/opt/swe-gui/app"
test -x "$source_app/bin/focuswriter"
printf '%s  %s\n' "$binary_sha" "$source_app/bin/focuswriter" | sha256sum --status --check -
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
cp -a "$source_app/." "$app_root/"
chmod -R a+rX "$app_root"
install -o root -g root -m 0755 "$script_dir/launcher.sh" "$bin_root/focuswriter"
printf '%s  %s\n' "$binary_sha" "$app_root/bin/focuswriter" | sha256sum --status --check -
ldd "$app_root/bin/focuswriter" > "$private_root/ldd.txt"
if grep -q 'not found' "$private_root/ldd.txt"; then
  echo 'FocusWriter runtime dependencies are missing' >&2
  exit 1
fi
plugin=/usr/lib/x86_64-linux-gnu/qt6/plugins/platforms/libqxcb.so
test -f "$plugin"
ldd "$plugin" > "$private_root/ldd-xcb.txt"
if grep -q 'not found' "$private_root/ldd-xcb.txt"; then
  echo 'FocusWriter xcb platform plugin dependencies are missing' >&2
  exit 1
fi
dpkg-query -W libqt6core6 libqt6gui6 libqt6widgets6 libqt6network6 \
  libqt6printsupport6 libqt6multimedia6 qt6-qpa-plugins libhunspell-1.7-0 zlib1g libgl1 \
  > "$private_root/runtime-packages.tsv"
python3 - "$app_root/install-receipt.json" "$pin" "$archive_sha" "$binary_sha" <<'PY'
import datetime
import json
from pathlib import Path
import sys

path = Path(sys.argv[1])
receipt = {
    "app": "focuswriter", "build_result": "success", "status": "installed",
    "source_commit": sys.argv[2], "version": "1.9.0",
    "runtime_archive_sha256": sys.argv[3], "binary_sha256": sys.argv[4],
    "binary_path": "/opt/swe-gui/apps/focuswriter/bin/focuswriter",
    "entrypoint": "/opt/swe-gui/bin/focuswriter",
    "build_identity": "accepted historical source build bundled build; identical binary and archive SHA-256",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
path.chmod(0o644)
PY
rm -rf -- "$stage"
echo "FocusWriter 1.9.0 installed from fixed source commit $pin"

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/focuswriter
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
