#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/scribus
app_root=/opt/swe-gui/apps/scribus
old_prefix=/opt/swe-gui/app
bin_root=/opt/swe-gui/bin
pin=29a55b66a3a262a28713b9c734ae71a4bb20d533
archive_sha=4181bb0122db5b04895bfd10eb1d2702bb8c9deac642920b6b10a32d3468c5af
binary_sha=7357f77f8fcf31589538a063aa4de7e87824b3b5e3d807459cbace5aed74e897

fail() { printf 'Scribus install: %s\n' "$*" >&2; exit 1; }
[[ "$(id -u)" == 0 ]] || fail 'run as root'
[[ "$(uname -m)" == x86_64 ]] || fail 'requires x86_64'
# shellcheck disable=SC1091
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || fail 'requires Ubuntu 22.04'
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 /opt/swe-gui/apps "$bin_root"

[[ -f "$here/assets/runtime-bundle.tar.gz" ]] || fail 'fixed runtime bundle missing'
printf '%s  %s\n' "$archive_sha" "$here/assets/runtime-bundle.tar.gz" | sha256sum --status -c - \
  || fail 'fixed runtime bundle hash mismatch'

# The selected source build was produced on this OS. Install its ordinary native
# runtime dependencies, then place the bit-identical binary and bundled Qt/deps.
ubuntu_sources=/opt/swe-gui/apt/scribus-ubuntu.list
[[ -r /usr/share/keyrings/ubuntu-archive-keyring.gpg ]] || fail 'Ubuntu archive keyring missing'
install -d -o root -g root -m 0755 /opt/swe-gui/apt
cat > "$ubuntu_sources" <<'APT'
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy-updates main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://security.ubuntu.com/ubuntu/ jammy-security main restricted universe multiverse
APT
apt_ubuntu() { apt-get -o "Dir::Etc::sourcelist=$ubuntu_sources" -o Dir::Etc::sourceparts=- "$@"; }
apt_ubuntu update -qq
DEBIAN_FRONTEND=noninteractive apt_ubuntu install -y --no-install-recommends \
  ca-certificates python3 libpython3.10 libboost-program-options1.74.0 libcairo2 liblcms2-2 \
  libhunspell-1.7-0 libfreetype6 libfontconfig1 libharfbuzz0b libharfbuzz-icu0 libicu70 \
  libjpeg-turbo8 libtiff5 libpng16-16 zlib1g libcups2 libxml2 libpoppler118 \
  libpoppler-cpp0v5 libpodofo0.9.7 \
  libopenjp2-7 libnss3 libcurl4 libgl1 libopengl0 libegl1 libxcb-cursor0 libxkbcommon-x11-0 \
  libxcb-xinerama0 libxcb-icccm4 libxcb-image0 libxcb-render-util0 \
  libxcb-keysyms1 libxcb-randr0 libxcb-render0 libxcb-shape0 libxcb-shm0 \
  libxcb-sync1 libxcb-xfixes0 libxcb-xkb1 libx11-6 libx11-xcb1 \
  libxext6 libxrender1 libxrandr2 libxi6 \
  libxcomposite1 libxdamage1 libxfixes3 libxkbcommon0 libdbus-1-3 \
  libasound2 libpulse0 libgomp1 poppler-utils

if [[ -e "$app_root" ]]; then
  [[ -x "$app_root/bin/scribus" ]] || fail 'existing app path is incomplete'
  printf '%s  %s\n' "$binary_sha" "$app_root/bin/scribus" | sha256sum --status -c - \
    || fail 'existing app path contains a different build'
else
  work="$(mktemp -d "$build_root/unpack.XXXXXXXX")"
  tar -xzf "$here/assets/runtime-bundle.tar.gz" -C "$work"
  [[ -x "$work/opt/swe-gui/app/bin/scribus" ]] || fail 'bundle lacks Scribus binary'
  printf '%s  %s\n' "$binary_sha" "$work/opt/swe-gui/app/bin/scribus" | sha256sum --status -c - \
    || fail 'bundle binary differs from the tested fixed build'
  mv "$work/opt/swe-gui/app" "$app_root"
  rm -rf -- "$work"
fi

# Build-only headers, CMake metadata and Qt documentation are not needed by
# the editor and must not be visible to the blind QA account after install.
rm -rf -- "$app_root/deps/include" "$app_root/deps/lib/pkgconfig" \
  "$app_root/include" "$app_root/lib/cmake" \
  "$app_root/qt/6.7.2/gcc_64/include" "$app_root/qt/6.7.2/gcc_64/doc" \
  "$app_root/qt/6.7.2/gcc_64/lib/cmake" \
  "$app_root/qt/6.7.2/gcc_64/mkspecs" \
  "$app_root/qt/6.7.2/gcc_64/metatypes" \
  "$app_root/qt/6.7.2/gcc_64/modules" \
  "$app_root/qt/6.7.2/gcc_64/phrasebooks" \
  "$app_root/qt/6.7.2/gcc_64/lib/objects-RelWithDebInfo" \
  "$app_root/qt/6.7.2/gcc_64/qml/Qt/test"
rm -f -- "$app_root"/lib/*.a "$app_root"/qt/6.7.2/gcc_64/lib/*.a
rm -f -- "$app_root/qt/6.7.2/gcc_64/libexec/qt-testrunner.py" \
  "$app_root/qt/6.7.2/gcc_64/libexec/sanitizer-testrunner.py"

# The selected binary's installed data paths use this original prefix.
if [[ -e "$old_prefix" && ! -L "$old_prefix" ]]; then
  fail 'original build prefix is occupied by another installation'
fi
if [[ -L "$old_prefix" ]]; then
  [[ "$(readlink -f "$old_prefix")" == "$app_root" ]] || fail 'original prefix points elsewhere'
else
  ln -s "$app_root" "$old_prefix"
fi
install -o root -g root -m 0755 "$here/launcher.sh" "$bin_root/scribus"
printf '%s  %s\n' "$binary_sha" "$app_root/bin/scribus" | sha256sum --status -c - \
  || fail 'installed binary differs from tested build'

python3 - "$app_root/install-receipt.json" "$pin" "$archive_sha" "$binary_sha" <<'PY'
from datetime import datetime, timezone
import json
from pathlib import Path
import sys

receipt, pin, archive_sha, binary_sha = sys.argv[1:]
data = {
    "app": "scribus", "status": "installed", "build_result": "success",
    "build_mode": "selected fixed-pin source-build runtime bundle",
    "source_commit": pin, "version": "1.7.4.svn",
    "installed_at_utc": datetime.now(timezone.utc).isoformat(),
    "runtime_archive_sha256": archive_sha, "binary_sha256": binary_sha,
    "qt_version": "6.7.2",
    "binary_path": "/opt/swe-gui/apps/scribus/bin/scribus",
    "launcher_path": "/opt/swe-gui/bin/scribus",
}
Path(receipt).write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
PY
chmod 0644 "$app_root/install-receipt.json"

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/scribus
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
