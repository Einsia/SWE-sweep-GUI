#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/fritzing
bin_root=/opt/swe-gui/bin
build_root=/var/lib/swe-gui/build/fritzing
archive="$script_dir/assets/runtime-bundle.tar.gz"
archive_sha=80bcb323865db08374922993875ba3f7c420462da62c748f70664a7a3a20fcd4
binary_sha=28f2ee6fb30e27fdc1bc33535586b4ef54ccd8988dddadefc0a6e5757163346d
pin=30fb247092eff5f8eff17ccf4d7dd354652cccdb

die() { printf 'Fritzing install: %s\n' "$*" >&2; exit 1; }
[[ $(id -u) == 0 ]] || die 'run as root'
[[ $(uname -m) == x86_64 ]] || die 'requires x86_64 Ubuntu'
. /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 22.04 ]] || die 'requires Ubuntu 22.04'
[[ -f $archive ]] || die 'missing frozen runtime archive'
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check - \
  || die 'frozen runtime archive hash mismatch'

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 /opt/swe-gui/apps "$bin_root"
if [[ ! -d $app_root ]]; then
  apt-get -o Dir::Etc::sourceparts=- update -qq
  DEBIAN_FRONTEND=noninteractive apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
    libgl1 libopengl0 libxkbcommon-x11-0 libxcb-cursor0 libxcb-xinerama0 \
    libxcb-keysyms1 libxcb-image0 libxcb-render-util0 libxcb-icccm4 \
    libxcb-randr0 libxcb-shape0 libxcb-xfixes0 libxcb-sync1 libxcb-xinput0 \
    libssl3 libcurl4 libssh2-1

  stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
  tar -xzf "$archive" -C "$stage" --strip-components=3 opt/swe-gui/app
  [[ -x $stage/bin/Fritzing && -s $stage/share/fritzing/parts/parts.db ]] \
    || die 'archive lacks Fritzing or its parts database'
  printf '%s  %s\n' "$binary_sha" "$stage/bin/Fritzing" | sha256sum --status --check - \
    || die 'archive binary differs from pinned tested build'
  chmod -R a+rX "$stage"
  mv -- "$stage" "$app_root"
fi

[[ -x $app_root/bin/Fritzing && -s $app_root/share/fritzing/parts/parts.db ]] \
  || die 'incomplete installed runtime'
printf '%s  %s\n' "$binary_sha" "$app_root/bin/Fritzing" | sha256sum --status --check - \
  || die 'installed binary differs from pinned tested build'
install -m 0644 "$script_dir/assets/fritzing_fr.qm" \
  "$app_root/share/fritzing/translations/fritzing_fr.qm"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/fritzing"
export LD_LIBRARY_PATH="$app_root/lib:$app_root/qt/6.8.3/gcc_64/lib"
ldd "$app_root/bin/Fritzing" > "$build_root/ldd.txt"
ldd "$app_root/qt/6.8.3/gcc_64/plugins/platforms/libqxcb.so" > "$build_root/ldd-xcb.txt"
if grep -q 'not found' "$build_root/ldd.txt" "$build_root/ldd-xcb.txt"; then
  die "unresolved runtime libraries; inspect $build_root/ldd*.txt"
fi

python3 - "$app_root/install-receipt.json" "$archive_sha" "$binary_sha" "$pin" <<'PY'
import datetime
import hashlib
import json
from pathlib import Path
import sys

path = Path(sys.argv[1])
launcher = Path('/opt/swe-gui/bin/fritzing')
receipt = {
    'app': 'fritzing',
    'status': 'installed',
    'build_result': 'success',
    'source_commit': sys.argv[4],
    'software_commit': sys.argv[4],
    'version': '1.0.7.2026-07-19. (native FZZ version of tested build)',
    'build_identity': 'bundled build',
    'runtime_archive_sha256': sys.argv[2],
    'binary_sha256': sys.argv[3],
    'french_catalog_sha256': hashlib.sha256((Path('/opt/swe-gui/apps/fritzing/share/fritzing/translations/fritzing_fr.qm')).read_bytes()).hexdigest(),
    'launcher_sha256': hashlib.sha256(launcher.read_bytes()).hexdigest(),
    'installed_at_utc': datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
path.write_text(json.dumps(receipt, indent=2) + '\n', encoding='utf-8')
path.chmod(0o644)
PY
printf 'Fritzing installed from frozen runtime at %s\n' "$pin"

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/fritzing
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
