#!/usr/bin/env bash
set -Eeuo pipefail
umask 022
package_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
app_root=/opt/swe-gui/apps/sioyek
qt_root="$app_root/qt/6.7.2/gcc_64"
bin_root=/opt/swe-gui/bin
private_root=/var/lib/swe-gui/build/sioyek
stage=
die() { printf 'Sioyek install: %s\n' "$*" >&2; exit 1; }
trap 'if [[ -n "$stage" && -d "$stage" ]]; then rm -rf -- "$stage"; fi' EXIT
[[ $(id -u) == 0 ]] || die 'run as root'
[[ $(uname -m) == x86_64 ]] || die 'requires x86_64 Ubuntu'
# shellcheck disable=SC1091
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || die 'requires Ubuntu 22.04'
id qa >/dev/null || die 'qa user must be prepared by the shared runtime'
# The bundle is validated before dependencies are installed or runtime files copied.
python3 "$package_dir/verify-runtime.py"
chmod 0700 "$package_dir"
export DEBIAN_FRONTEND=noninteractive
apt_ubuntu() {
    apt-get -o Dir::Etc::sourcelist=/etc/apt/sources.list -o Dir::Etc::sourceparts=- "$@"
}
apt_ubuntu update -qq
apt_ubuntu install -y --no-install-recommends \
    ca-certificates python3 libharfbuzz0b zlib1g libgl1 libglu1-mesa libx11-6 libxi6 \
    libxrandr2 libxcursor1 libjpeg-turbo8 libfreetype6 libgumbo1 libopenjp2-7 \
    libjbig2dec0 libxcb-cursor0 libxkbcommon-x11-0 libxcb-xinerama0 \
    libxcb-keysyms1 libxcb-image0 libxcb-render-util0 libxcb-icccm4 \
    libxcb-randr0 libxcb-shape0 libxcb-xfixes0 libxcb-sync1 libxcb-xinput0 \
    libpulse0 libdbus-1-3 libegl1 libfontconfig1 libglib2.0-0 libopengl0 \
    libxkbcommon0 libnss3 libasound2 libgstreamer1.0-0 libgstreamer-plugins-base1.0-0 \
    libgl1-mesa-dri libglx-mesa0 libx11-xcb1 libxcb1 libxcb-render0 libxcb-shm0 \
    libxcb-xkb1 libgssapi-krb5-2 libstdc++6 libgcc-s1 libc6 libspeechd2 \
    speech-dispatcher speech-dispatcher-espeak-ng libgstreamer-gl1.0-0 libatomic1 libbz2-1.0
for directory in /opt/swe-gui /opt/swe-gui/apps "$bin_root"; do
    [[ ! -L "$directory" ]] || die "managed runtime directory cannot be a symlink: $directory"
    install -d -o root -g root -m 0755 "$directory"
done
install -d -o root -g root -m 0700 "$private_root"
if [[ ! -e "$app_root" && ! -L "$app_root" ]]; then
    stage=$(mktemp -d /opt/swe-gui/apps/.sioyek-runtime.XXXXXXXX)
    chmod 0755 "$stage"
    python3 "$package_dir/verify-runtime.py" --extract "$stage" > "$private_root/archive-verification.json"
    install -m 0644 "$package_dir/runtime-provenance.json" "$stage/runtime-provenance.json"
    mv -- "$stage" "$app_root"
    stage=
else
    # Retry is allowed only for this exact managed deployment. Never merge a
    # partially different runtime or overwrite an unrelated app installation.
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
install -o root -g root -m 0755 "$package_dir/launcher.sh" "$bin_root/sioyek"
export LD_LIBRARY_PATH="$qt_root/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
"$qt_root/bin/qmake" -query QT_VERSION > "$private_root/qt-version.txt"
[[ $(cat "$private_root/qt-version.txt") == 6.7.2 ]] || die 'bundled Qt version mismatch'
for target in "$app_root/runtime/sioyek" "$qt_root/plugins/platforms/libqxcb.so"; do
    ldd "$target" > "$private_root/ldd-$(basename "$target").txt"
    if grep -q 'not found' "$private_root/ldd-$(basename "$target").txt"; then
        die "unresolved libraries in $target; see $private_root"
    fi
done
runuser -u qa -- test -x "$app_root/runtime/sioyek"
runuser -u qa -- test -r "$qt_root/plugins/platforms/libqxcb.so"
dpkg-query -W > "$private_root/installed-system-packages.tsv"
# Keep the archive's original build receipt intact; record this install separately.
python3 - "$package_dir/runtime-provenance.json" "$app_root" "$bin_root/sioyek" <<'RECEIPT'
import datetime, hashlib, json, sys
from pathlib import Path
manifest=json.loads(Path(sys.argv[1]).read_text())
app=Path(sys.argv[2]);launcher=Path(sys.argv[3])
receipt={'app':'sioyek','install_mode':'bundled_prebuilt_runtime','status':'installed',
         'installed_at_utc':datetime.datetime.now(datetime.timezone.utc).isoformat(),
         'runtime_archive_sha256':manifest['runtime_archive_sha256'],
         'binary_sha256':hashlib.sha256((app/'runtime/sioyek').read_bytes()).hexdigest(),
         'launcher_sha256':hashlib.sha256(launcher.read_bytes()).hexdigest(),
         'qt_version':'6.7.2','source_commit':manifest['source_commit'],
         'gui_smoke':'pending_shared_runtime','model_test':'not_run_by_installer'}
(app/'runtime-install-receipt.json').write_text(json.dumps(receipt,indent=2)+'\n')
RECEIPT
printf 'Sioyek installed from bundled runtime: source=%s Qt=6.7.2\n' \
    0e50b31b8f641e39c8dfd345222b2e410de454c3
