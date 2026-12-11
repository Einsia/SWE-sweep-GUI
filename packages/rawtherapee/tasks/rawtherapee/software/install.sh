#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/rawtherapee
build_root=/var/lib/swe-gui/build/rawtherapee
archive="$script_dir/assets/fixed-runtime.tar.gz"
archive_sha=dd82e25eec586164bd000946171e94c6629ee7101e1907f26785d29610f08b64
gui_sha=3c8fd0d1e624f968cd8470f2ca4d03a5d9c0a0fb765fadd449a224bc3ce295cd
cli_sha=8482fa9189a07dd0018e514c49bb319700aaec8e4742ce3c9bb0959ce68c665d
pin=5f486d3678b34c74ba0c63571c17babe20935019

[[ "$(id -u)" == 0 ]] || { echo 'RawTherapee install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'RawTherapee runtime requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'RawTherapee runtime requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 /opt/swe-gui/apps /opt/swe-gui/bin
if [[ -e /opt/swe-gui/app || -L /opt/swe-gui/app ]]; then
  [[ "$(readlink -f /opt/swe-gui/app)" == "$app_root" ]] || {
    echo '/opt/swe-gui/app belongs to a different installation' >&2; exit 1;
  }
fi

# The original tested build used /opt/swe-gui/app as its install prefix.
if [[ ! -x "$app_root/bin/rawtherapee" || ! -x "$app_root/bin/rawtherapee-cli" ]]; then
  ubuntu_sources="$build_root/ubuntu.list"
  test -r /usr/share/keyrings/ubuntu-archive-keyring.gpg
  printf '%s\n' \
    'deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy main restricted universe multiverse' \
    'deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy-updates main restricted universe multiverse' \
    'deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://security.ubuntu.com/ubuntu/ jammy-security main restricted universe multiverse' \
    > "$ubuntu_sources"
  apt_ubuntu() { apt-get -o "Dir::Etc::sourcelist=$ubuntu_sources" -o Dir::Etc::sourceparts=- "$@"; }
  apt_ubuntu update -qq
  DEBIAN_FRONTEND=noninteractive apt_ubuntu install -y --no-install-recommends \
    libgtkmm-3.0-1v5 libglibmm-2.4-1v5 libsigc++-2.0-0v5 liblcms2-2 \
    libfftw3-double3 libfftw3-single3 libjpeg-turbo8 libpng16-16 libtiff5 libraw20 libexiv2-27 \
    libexpat1 libcanberra-gtk3-0 libiptcdata0 librsvg2-2 librsvg2-common liblensfun1 libfmt8 python3
  work="$(mktemp -d "$build_root/extract.XXXXXXXX")"
  trap 'rm -rf -- "$work"' EXIT
  tar --extract --gzip --file "$archive" --directory "$work" --no-same-owner
  test -x "$work/opt/swe-gui/app/bin/rawtherapee"
  test -x "$work/opt/swe-gui/app/bin/rawtherapee-cli"
  install -d -o root -g root -m 0755 "$app_root"
  cp -a "$work/opt/swe-gui/app/." "$app_root/"
fi
if [[ ! -e /opt/swe-gui/app && ! -L /opt/swe-gui/app ]]; then
  ln -s "$app_root" /opt/swe-gui/app
fi
install -o root -g root -m 0755 "$script_dir/launcher.sh" /opt/swe-gui/bin/rawtherapee
test -x "$app_root/bin/rawtherapee-cli"
grep -Fxq "Version: 5f486d3" "$app_root/share/doc/rawtherapee/AboutThisBuild.txt"
printf '%s  %s\n%s  %s\n' \
  "$gui_sha" "$app_root/bin/rawtherapee" \
  "$cli_sha" "$app_root/bin/rawtherapee-cli" | sha256sum --status --check -

python3 - "$app_root" "$pin" "$archive_sha" <<'PY'
import hashlib
import json
from pathlib import Path
import sys
from datetime import datetime, timezone

root, pin, archive_sha = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
binary = root / "bin/rawtherapee"
receipt = {
    "app": "rawtherapee", "build_result": "success", "status": "installed",
    "source_commit": pin, "version": "5f486d3",
    "build_method": "verified fixed-pin public runtime bundle",
    "runtime_archive_sha256": archive_sha,
    "binary_sha256": hashlib.sha256(binary.read_bytes()).hexdigest(),
    "installed_at_utc": datetime.now(timezone.utc).isoformat(),
}
(root / "install-receipt.json").write_text(json.dumps(receipt, indent=2) + "\n")
PY

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/rawtherapee
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
