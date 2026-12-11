#!/usr/bin/env bash
set -Eeuo pipefail
umask 022
package_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
app_root=/opt/swe-gui/apps/orange
runtime="$app_root/venv"
bin_root=/opt/swe-gui/bin
private_root=/var/lib/swe-gui/build/orange
stage=
die() { printf 'Orange install: %s\n' "$*" >&2; exit 1; }
trap 'if [[ -n "$stage" && -d "$stage" ]]; then rm -rf -- "$stage"; fi' EXIT
[[ $(id -u) == 0 ]] || die 'run as root'
[[ $(uname -m) == x86_64 ]] || die 'requires x86_64 Ubuntu'
# shellcheck disable=SC1091
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || die 'requires Ubuntu 22.04'
id qa >/dev/null || die 'qa user must be prepared by the shared runtime'
python3 "$package_dir/verify-runtime.py"
# Retained build sources remain inaccessible to the qa account.
chmod 0700 "$package_dir"
export DEBIAN_FRONTEND=noninteractive
apt_ubuntu() {
    apt-get -o Dir::Etc::sourcelist=/etc/apt/sources.list -o Dir::Etc::sourceparts=- "$@"
}
apt_ubuntu update -qq
apt_ubuntu install -y --no-install-recommends \
    python3.10 graphviz libasound2 libdbus-1-3 libegl1 libfontconfig1 \
    libfreetype6 libgl1 libglib2.0-0 libgomp1 libnss3 libx11-xcb1 \
    libxkbcommon-x11-0 libxcb-cursor0 libxcb-icccm4 libxcb-image0 \
    libxcb-keysyms1 libxcb-randr0 libxcb-render-util0 libxcb-shape0 \
    libxcb-sync1 libxcb-xfixes0 libxcb-xinerama0 libxcb-xkb1
python3.10 -I -c 'import sys; assert sys.version_info[:2] == (3, 10)'
for directory in /opt/swe-gui /opt/swe-gui/apps "$bin_root"; do
    [[ ! -L "$directory" ]] || die "managed runtime directory cannot be a symlink: $directory"
    install -d -o root -g root -m 0755 "$directory"
done
install -d -o root -g root -m 0700 "$private_root"
if [[ ! -e "$app_root" && ! -L "$app_root" ]]; then
    stage=$(mktemp -d /opt/swe-gui/apps/.orange-runtime.XXXXXXXX)
    chmod 0755 "$stage"
    python3 "$package_dir/verify-runtime.py" --extract "$stage" > "$private_root/archive-verification.json"
    install -m 0644 "$package_dir/runtime-provenance.json" "$stage/runtime-provenance.json"
    mv -- "$stage" "$app_root"
    stage=
else
    [[ ! -L "$app_root" && -f "$app_root/runtime-provenance.json" ]] \
        || die 'existing runtime lacks this bundle identity; use a fresh VM'
    cmp -s "$package_dir/runtime-provenance.json" "$app_root/runtime-provenance.json" \
        || die 'existing runtime provenance differs; use a fresh VM'
fi
python3 - "$package_dir/runtime-provenance.json" "$app_root" <<'VERIFY'
import hashlib, json, sys
from pathlib import Path
manifest=json.loads(Path(sys.argv[1]).read_text())
root=Path(sys.argv[2])
for name, expected in manifest['key_files_sha256'].items():
    p=root/name
    if p.is_symlink() or hashlib.sha256(p.read_bytes()).hexdigest()!=expected:
        raise SystemExit('Installed runtime SHA256 mismatch: '+name)
VERIFY
install -o root -g root -m 0755 "$package_dir/launcher.sh" "$bin_root/orange"
# Verify the restored Python ABI and installed dependency metadata without pip
# installation or source compilation. GUI startup belongs to the shared runtime.
"$runtime/bin/python" -I - "$package_dir/runtime-provenance.json" <<'VERSIONS'
import importlib.metadata, json, sys
from PyQt5.QtCore import QT_VERSION_STR
manifest=json.load(open(sys.argv[1]))
assert sys.version_info[:2] == (3,10)
for name, expected in manifest['runtime_dependencies'].items():
    observed=importlib.metadata.version(name)
    if observed!=expected:
        raise SystemExit(f'{name} version mismatch: {observed} != {expected}')
assert importlib.metadata.version('Orange3') == manifest['orange3_version']
assert QT_VERSION_STR == manifest['qt_version']
VERSIONS
qt_root="$runtime/lib/python3.10/site-packages/PyQt5/Qt5"
for target in "$qt_root/lib/libQt5Core.so.5" "$qt_root/plugins/platforms/libqxcb.so"; do
    LD_LIBRARY_PATH="$qt_root/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
        ldd "$target" > "$private_root/ldd-$(basename "$target").txt"
    if grep -q 'not found' "$private_root/ldd-$(basename "$target").txt"; then
        die "unresolved libraries in $target; see $private_root"
    fi
done
runuser -u qa -- test -x "$runtime/bin/python"
runuser -u qa -- test -r "$qt_root/plugins/platforms/libqxcb.so"
dpkg-query -W > "$private_root/installed-system-packages.tsv"
"$runtime/bin/python" -I - "$package_dir/runtime-provenance.json" "$app_root" "$bin_root/orange" <<'RECEIPT'
import datetime, hashlib, json, platform, sys
from pathlib import Path
manifest=json.loads(Path(sys.argv[1]).read_text())
app=Path(sys.argv[2]);launcher=Path(sys.argv[3])
receipt={'app':'orange','install_mode':'bundled_prebuilt_runtime','status':'installed',
         'installed_at_utc':datetime.datetime.now(datetime.timezone.utc).isoformat(),
         'runtime_archive_sha256':manifest['runtime_archive_sha256'],
         'launcher_sha256':hashlib.sha256(launcher.read_bytes()).hexdigest(),
         'python_version':platform.python_version(),'source_commit':manifest['source_commit'],
         'gui_smoke':'pending_shared_runtime','model_test':'not_run_by_installer'}
(app/'runtime-install-receipt.json').write_text(json.dumps(receipt,indent=2)+'\n')
RECEIPT
printf 'Orange installed from bundled Python 3.10 runtime: source=%s\n' \
    52df1662b15fd869a5a32668740da5729785d33f
