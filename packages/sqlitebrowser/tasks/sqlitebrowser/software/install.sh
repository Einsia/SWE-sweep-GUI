#!/usr/bin/env bash
set -Eeuo pipefail
umask 022
package_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
app_root=/opt/swe-gui/app
interface_root=/opt/swe-gui/apps/sqlitebrowser
bin_root=/opt/swe-gui/bin
private_root=/var/lib/swe-gui/build/sqlitebrowser
stage=
die() { printf 'SQLite Browser install: %s\n' "$*" >&2; exit 1; }
trap 'if [[ -n "$stage" && -d "$stage" ]]; then rm -rf -- "$stage"; fi' EXIT
[[ $(id -u) == 0 ]] || die 'run as root'
[[ $(uname -m) == x86_64 ]] || die 'requires x86_64 Ubuntu'
# shellcheck disable=SC1091
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || die 'requires Ubuntu 22.04'
id qa >/dev/null || die 'qa user must be prepared by the shared runtime'
python3 "$package_dir/verify-runtime.py"
chmod 0700 "$package_dir"
# Preserve the original payload prefix. Reject unrelated/partial installations.
for directory in /opt/swe-gui /opt/swe-gui/apps "$bin_root"; do
    [[ ! -L "$directory" ]] || die "managed directory cannot be a symlink: $directory"
    install -d -o root -g root -m 0755 "$directory"
done
if [[ -e "$interface_root" || -L "$interface_root" ]]; then
    [[ -L "$interface_root" && $(readlink "$interface_root") == "$app_root" ]] \
        || die 'existing interface path is not this runtime alias; use a fresh VM'
fi
if [[ -e "$app_root" || -L "$app_root" ]]; then
    [[ ! -L "$app_root" && -f "$app_root/runtime-provenance.json" ]] \
        || die 'existing payload prefix is not this managed installation; use a fresh VM'
    cmp -s "$package_dir/runtime-provenance.json" "$app_root/runtime-provenance.json" \
        || die 'existing runtime provenance differs; use a fresh VM'
fi
export DEBIAN_FRONTEND=noninteractive
apt_ubuntu() {
    apt-get -o Dir::Etc::sourcelist=/etc/apt/sources.list -o Dir::Etc::sourceparts=- "$@"
}
apt_ubuntu update -qq
apt_ubuntu install -y --no-install-recommends \
    ca-certificates python3 sqlite3 libqt5network5 libqt5xml5 libsqlite3-0 \
    libqt5printsupport5 libqt5widgets5 libqt5gui5 libqt5core5a \
    libstdc++6 libgcc-s1 libc6 libgl1-mesa-dri libglx-mesa0
install -d -o root -g root -m 0700 "$private_root"
if [[ ! -d "$app_root" ]]; then
    stage=$(mktemp -d /opt/swe-gui/.sqlitebrowser-runtime.XXXXXXXX)
    chmod 0755 "$stage"
    python3 "$package_dir/verify-runtime.py" --extract "$stage" > "$private_root/archive-verification.json"
    install -o root -g root -m 0644 "$package_dir/runtime-provenance.json" "$stage/runtime-provenance.json"
    mv -- "$stage" "$app_root"
    stage=
fi
python3 - "$package_dir/runtime-provenance.json" "$app_root" <<'VERIFY'
import hashlib, json, sys
from pathlib import Path
manifest=json.loads(Path(sys.argv[1]).read_text())
root=Path(sys.argv[2])
for name, expected in manifest['key_files_sha256'].items():
    target=root/name
    if target.is_symlink() or hashlib.sha256(target.read_bytes()).hexdigest()!=expected:
        raise SystemExit('Installed runtime SHA256 mismatch: '+name)
VERIFY
if [[ ! -L "$interface_root" ]]; then
    ln -s "$app_root" "$interface_root"
fi
install -o root -g root -m 0755 "$package_dir/launcher.sh" "$bin_root/sqlitebrowser"
install -d -o root -g root -m 0755 /usr/local/share/applications
install -o root -g root -m 0644 "$package_dir/sqlitebrowser.desktop" \
    /usr/local/share/applications/sqlitebrowser.desktop
binary="$app_root/bin/sqlitebrowser"
ldd "$binary" > "$private_root/linkage.txt"
if grep -q 'not found' "$private_root/linkage.txt"; then
    die "unresolved shared libraries; see $private_root/linkage.txt"
fi
# Read versions from the exact libraries selected by the dynamic linker; no
# compiler/qmake or application launch is required for this runtime install.
python3 - "$private_root/linkage.txt" "$private_root/runtime-versions.json" <<'VERSIONS'
import ctypes, json, re, sys
from pathlib import Path
linkage=Path(sys.argv[1]).read_text()
versions={}
for soname, symbol, key, expected in [
    ('libQt5Core.so.5', 'qVersion', 'qt_version', '5.15.3'),
    ('libsqlite3.so.0', 'sqlite3_libversion', 'sqlite_version', '3.37.2'),
]:
    match=re.search(r'^\s*'+re.escape(soname)+r'\s+=>\s+(\S+)',linkage,re.M)
    if not match:
        raise SystemExit('Missing runtime library: '+soname)
    lib=ctypes.CDLL(match.group(1))
    # Qt builds may expose qVersion with C or C++ symbol linkage.
    func=getattr(lib, symbol, None)
    if func is None and symbol=='qVersion':
        func=getattr(lib, '_Z8qVersionv', None)
    if func is None:
        raise SystemExit('Missing library version function: '+symbol)
    func.restype=ctypes.c_char_p
    version=func().decode('ascii')
    if version!=expected:
        raise SystemExit('Unsupported '+key+': '+version+'; expected '+expected)
    versions[key]=version
Path(sys.argv[2]).write_text(json.dumps(versions,indent=2)+'\n')
VERSIONS
runuser -u qa -- test -x "$interface_root/bin/sqlitebrowser"
runuser -u qa -- test -r "$interface_root/share/icons/hicolor/256x256/apps/sqlitebrowser.png"
dpkg-query -W > "$private_root/installed-system-packages.tsv"
python3 - "$package_dir/runtime-provenance.json" "$app_root" "$private_root/runtime-versions.json" <<'RECEIPT'
import datetime, hashlib, json, sys
from pathlib import Path
manifest=json.loads(Path(sys.argv[1]).read_text())
app=Path(sys.argv[2]);versions=json.loads(Path(sys.argv[3]).read_text())
receipt={'schema_version':1,'app':'sqlitebrowser','install_mode':'bundled_prebuilt_runtime',
         'status':'installed','installed_at_utc':datetime.datetime.now(datetime.timezone.utc).isoformat(),
         'source_commit':manifest['source_commit'],'source_tree':manifest['source_tree'],
         'runtime_archive_sha256':manifest['runtime_archive_sha256'],
         'binary_path':str(app/'bin/sqlitebrowser'),
         'binary_sha256':hashlib.sha256((app/'bin/sqlitebrowser').read_bytes()).hexdigest(),
         'build_result':'success','build_result_scope':'historical bundled build; legacy controller compatibility',
         'new_build_performed':False,'qa_revalidated_for_this_binary':False,
         'gui_smoke':'pending_shared_runtime','model_test':'not_run_by_installer',**versions}
(app/'install-receipt.json').write_text(json.dumps(receipt,indent=2)+'\n')
RECEIPT
chmod 0644 "$app_root/install-receipt.json"
printf 'DB Browser for SQLite 3.13.99 installed from pinned runtime (Qt 5.15.3, SQLite 3.37.2)\n'
