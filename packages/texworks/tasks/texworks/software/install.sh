#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/texworks
build_root=/var/lib/swe-gui/build/texworks
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=8087d1c8c471c80a2c37722a3e93da5cf90ecc379bea56386770fd9fb60e499a
binary_sha=8058a1a30f2c4c5bb2175f7435be27f30e9ad3912bc6c880ba9b25e6dffe92ef
source_commit=eb727aa73d94084ab0f172643dad586da8ada983

[[ "$(id -u)" == 0 ]] || { echo 'TeXworks install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'TeXworks requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || {
  echo 'TeXworks package requires Ubuntu 22.04' >&2; exit 1;
}
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
install -d -o root -g root -m 0755 /opt/swe-gui/apt
ubuntu_sources=/opt/swe-gui/apt/texworks-ubuntu.list
[[ -r /usr/share/keyrings/ubuntu-archive-keyring.gpg ]] || {
  echo 'Ubuntu archive keyring missing' >&2; exit 1;
}
printf '%s\n' \
  'deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy main restricted universe multiverse' \
  'deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy-updates main restricted universe multiverse' \
  'deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://security.ubuntu.com/ubuntu/ jammy-security main restricted universe multiverse' \
  > "$ubuntu_sources"
chmod 0644 "$ubuntu_sources"
apt_ubuntu() { apt-get -o "Dir::Etc::sourcelist=$ubuntu_sources" -o Dir::Etc::sourceparts=- "$@"; }
apt_ubuntu update -qq
DEBIAN_FRONTEND=noninteractive apt_ubuntu install -y --no-install-recommends \
  libqt5core5a libqt5gui5 libqt5widgets5 libqt5network5 libqt5printsupport5 \
  libqt5concurrent5 libqt5qml5 libqt5xml5 libqt5dbus5 \
  libqt5svg5 libpoppler-qt5-1 libhunspell-1.7-0 libsynctex2 zlib1g \
  texlive-latex-base texlive-latex-recommended texlive-luatex texlive-xetex \
  kwin-x11 plasma-workspace kde-config-gtk-style kwrite xserver-xephyr xdg-utils
command -v pdflatex >/dev/null
command -v lualatex >/dev/null
command -v xelatex >/dev/null
command -v startplasma-x11 >/dev/null
command -v Xephyr >/dev/null

work="$(mktemp -d "$build_root/stage.XXXXXXXX")"
trap 'rm -rf -- "$work"' EXIT
tar -xzf "$archive" -C "$work"
[[ -x "$work/opt/swe-gui/app/bin/texworks" ]] || {
  echo 'Frozen TeXworks binary missing from archive' >&2; exit 1;
}
printf '%s  %s\n' "$binary_sha" "$work/opt/swe-gui/app/bin/texworks" | sha256sum --status --check -
cp -a "$work/opt/swe-gui/app/." "$app_root/"
printf '%s  %s\n' "$binary_sha" "$app_root/bin/texworks" | sha256sum --status --check -

# The historical CMake prefix was /opt/swe-gui/app; retain that resource path.
if [[ ! -e /opt/swe-gui/app && ! -L /opt/swe-gui/app ]]; then
  ln -s "$app_root" /opt/swe-gui/app
elif [[ "$(readlink -f /opt/swe-gui/app)" != "$app_root" ]]; then
  echo 'Conflicting /opt/swe-gui/app installation' >&2; exit 1
fi
install -m 0755 "$script_dir/launcher.sh" "$bin_root/texworks"
ldd "$app_root/bin/texworks" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  echo 'TeXworks runtime dependency missing' >&2; exit 1
fi
python3 - "$app_root/install-receipt.json" <<'PY'
import datetime
import json
from pathlib import Path
import sys

receipt = {
    "app": "texworks",
    "status": "installed",
    "build_result": "success",
    "source_commit": "eb727aa73d94084ab0f172643dad586da8ada983",
    "version": "0.7 (personal)",
    "version_source": "fixed source-build receipt and original pinned runtime observation",
    "source_build_attempt": "bundled build",
    "runtime_archive_sha256": "8087d1c8c471c80a2c37722a3e93da5cf90ecc379bea56386770fd9fb60e499a",
    "binary_sha256": "8058a1a30f2c4c5bb2175f7435be27f30e9ad3912bc6c880ba9b25e6dffe92ef",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "entrypoint": "/opt/swe-gui/bin/texworks",
}
Path(sys.argv[1]).write_text(json.dumps(receipt, indent=2) + "\n")
PY
chmod 0644 "$app_root/install-receipt.json"
