#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/nomacs
app_root=/opt/swe-gui/apps/nomacs
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/runtime-bundle.tar.gz"
source_commit=206fd116c47de916d93b4aeadc246643e0982340
archive_sha=fe1612ffa195ed4fb539d2320231a863d80582149b2198ea5163e5c8b3c1fbff
binary_sha=accb532fdf07aaf56239c4894dcc1c4914aa63a352051c2fd1e3fa2d80ee56ea

[[ "$(id -u)" == 0 ]] || { printf 'nomacs install requires root\n' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 && "$(uname -m)" == x86_64 ]]
[[ -f "$archive" ]]
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"

# The archive is the collected output of the pinned source build, not a package-manager nomacs release.
if [[ ! -x "$app_root/bin/nomacs" ]] || ! printf '%s  %s\n' "$binary_sha" "$app_root/bin/nomacs" | sha256sum --status --check -; then
  [[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
  /opt/swe-gui/bin/apt-build update -qq
  DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build install -y --no-install-recommends \
    libqt6widgets6 libqt6svg6 libqt6network6 libqt6printsupport6 \
    libqt6concurrent6 libqt6dbus6 libqt6core5compat6 qt6-qpa-plugins \
    libopencv-core4.5d libopencv-imgproc4.5d libexiv2-27 libtiff5 \
    libgl1 libopengl0 libegl1 > "$build_root/apt.log" 2>&1
  work="$(mktemp -d "$build_root/stage.XXXXXXXX")"
  tar -xzf "$archive" -C "$work"
  [[ -x "$work/opt/swe-gui/app/bin/nomacs" ]]
  printf '%s  %s\n' "$binary_sha" "$work/opt/swe-gui/app/bin/nomacs" | sha256sum --status --check -
  cp -a "$work/opt/swe-gui/app/." "$app_root/"
  chmod -R a+rX "$app_root"
  rm -rf -- "$work"
fi

printf '%s  %s\n' "$binary_sha" "$app_root/bin/nomacs" | sha256sum --status --check -
install -m 0755 "$script_dir/launcher.sh" "$bin_root/nomacs"
ldd "$app_root/bin/nomacs" > "$build_root/ldd.txt"
! grep -q 'not found' "$build_root/ldd.txt"
QT_QPA_PLATFORM=offscreen "$app_root/bin/nomacs" --version > "$build_root/version.txt" 2>&1
grep -Fq 'Image Lounge 3.23.4' "$build_root/version.txt"

python3 - "$app_root/install-receipt.json" "$source_commit" "$archive_sha" "$binary_sha" <<'PY'
import datetime, json, pathlib, sys
path = pathlib.Path(sys.argv[1])
record = {
    'app': 'nomacs', 'build_result': 'success', 'status': 'installed',
    'source_commit': sys.argv[2], 'runtime_archive_sha256': sys.argv[3],
    'binary_sha256': sys.argv[4], 'version': 'Image Lounge 3.23.4',
    'binary_path': '/opt/swe-gui/apps/nomacs/bin/nomacs',
    'launcher_path': '/opt/swe-gui/bin/nomacs',
    'installed_at_utc': datetime.datetime.now(datetime.timezone.utc).isoformat(),
    'build_mode': 'verified collected output of pinned source build',
}
path.write_text(json.dumps(record, indent=2) + '\n')
PY
chmod 0644 "$app_root/install-receipt.json"
