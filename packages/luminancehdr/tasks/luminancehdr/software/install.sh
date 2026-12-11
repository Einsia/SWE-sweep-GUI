#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/luminancehdr
bin_root=/opt/swe-gui/bin
build_root=/var/lib/swe-gui/build/luminancehdr
archive="$script_dir/assets/runtime-bundle.tar.gz"
archive_sha=4ae0184f9ffd4a244850ee051aae134fd3ca772dce5c6b273608da9d61faba40
binary_sha=c35426f08190c4e839d7169b238a19da05be85bb88f4e4253e5f37dca888951b
pin=e1c7cc3a9d9258133e54c6774e2fd2285fa4ea5f

[[ "$(id -u)" == 0 ]] || { printf 'Install as root\n' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 && "$(uname -m)" == x86_64 ]] || {
  printf 'Requires Ubuntu 22.04 x86_64\n' >&2; exit 1;
}
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root" /opt/swe-gui/materials/luminancehdr

# The selected immutable archive was built from the assigned commit in the
# recorded repair attempt; the binary hash also binds this install to that run.
[[ -x /opt/swe-gui/bin/apt-build ]] || { printf 'Missing staged Ubuntu package source\n' >&2; exit 1; }
DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build update -qq
DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  libqt5core5a libqt5gui5 libqt5widgets5 libqt5svg5 libqt5webkit5 libqt5sql5-sqlite \
  libexiv2-27 libraw20 libtiff5 libpng16-16 libjpeg-turbo8 libfftw3-double3 libfftw3-single3 \
  libgsl27 libcfitsio9 libopenexr25 liblcms2-2 libboost-thread1.74.0 \
  libboost-program-options1.74.0 libboost-filesystem1.74.0 libboost-system1.74.0 \
  libboost-date-time1.74.0 libboost-chrono1.74.0 libboost-atomic1.74.0 \
  libqt5concurrent5 libqt5network5 libqt5xml5 libqt5printsupport5 \
  imagemagick > "$build_root/apt.log" 2>&1

stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
tar -xzf "$archive" -C "$stage" --strip-components=3 opt/swe-gui/app
[[ -x "$stage/bin/luminance-hdr" && -x "$stage/bin/luminance-hdr-cli" ]] || {
  printf 'Fixed runtime archive missing expected executables\n' >&2; exit 1;
}
printf '%s  %s\n' "$binary_sha" "$stage/bin/luminance-hdr" | sha256sum --status --check -
cp -a "$stage/." "$app_root/"
chmod -R a+rX "$app_root"
if [[ -L /opt/swe-gui/app ]]; then
  [[ "$(readlink /opt/swe-gui/app)" == "$app_root" ]] || {
    printf 'Existing build-prefix link points elsewhere\n' >&2; exit 1;
  }
elif [[ -e /opt/swe-gui/app ]]; then
  printf 'Existing build-prefix path prevents fixed resource mapping\n' >&2; exit 1
else
  ln -s "$app_root" /opt/swe-gui/app
fi
cp -a "$script_dir/assets/materials/." /opt/swe-gui/materials/luminancehdr/
chmod -R a+rX /opt/swe-gui/materials/luminancehdr
install -m 0755 "$script_dir/launcher.sh" "$bin_root/luminancehdr"
for executable in luminance-hdr luminance-hdr-cli; do
  ldd "$app_root/bin/$executable" > "$build_root/ldd-$executable.txt"
  if grep -q 'not found' "$build_root/ldd-$executable.txt"; then
    printf 'Unresolved %s libraries; see %s/ldd-%s.txt\n' \
      "$executable" "$build_root" "$executable" >&2
    exit 1
  fi
done
python3 - "$app_root/install-receipt.json" "$app_root/bin/luminance-hdr" "$pin" "$archive_sha" <<'PY'
import datetime, hashlib, json, pathlib, sys
receipt, binary = map(pathlib.Path, sys.argv[1:3])
pin, archive_sha = sys.argv[3:]
record = {
    'app': 'luminancehdr', 'build_result': 'success', 'status': 'installed',
    'source_commit': pin, 'version': '2.6.1_GIT-e1c7cc',
    'build_origin': 'bundled build',
    'runtime_archive_sha256': archive_sha,
    'binary_sha256': hashlib.sha256(binary.read_bytes()).hexdigest(),
    'installed_at_utc': datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
receipt.write_text(json.dumps(record, indent=2) + '\n', encoding='utf-8')
PY
chmod 0644 "$app_root/install-receipt.json"
