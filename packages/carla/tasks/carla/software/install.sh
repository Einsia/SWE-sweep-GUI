#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$script_dir/assets/runtime.tar.gz"
archive_sha=0d8d0dde7fbf366ceae5f3e1d24a2bc559b64b18e38e4f23234ca7f5c029bb57
launcher_sha=d43938d1d4ba32e8eccb109866b973837f22431984ae2052cff1df31f91bb016
main_sha=c7f4ff22f733d5b6488303cd7ee60f7951c845c76a8ad3828002d4b0457fb38b
pin=6157a6e85dd667db60d2eea29b253cbacbf1d3e7
build_root=/var/lib/swe-gui/build/carla
app_root=/opt/swe-gui/apps/carla

[[ "$(id -u)" == 0 ]] || { echo 'Carla install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Carla install requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Carla install requires Ubuntu 22.04' >&2; exit 1; }
[[ -f "$archive" ]] || { echo 'Fixed runtime archive missing' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 /opt/swe-gui/apps /opt/swe-gui/bin /opt/swe-gui/materials /opt/swe-gui/manuals
if [[ -e /opt/swe-gui/app || -L /opt/swe-gui/app ]]; then
  [[ -L /opt/swe-gui/app && "$(readlink -f /opt/swe-gui/app)" == "$app_root" ]] || {
    echo '/opt/swe-gui/app is owned by another installation' >&2; exit 1;
  }
fi

ubuntu_sources=/opt/swe-gui/apt/carla-ubuntu.list
[[ -r /usr/share/keyrings/ubuntu-archive-keyring.gpg ]] || { echo 'Ubuntu archive keyring missing' >&2; exit 1; }
install -d -o root -g root -m 0755 /opt/swe-gui/apt
cat > "$ubuntu_sources" <<'APT'
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy-updates main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://security.ubuntu.com/ubuntu/ jammy-security main restricted universe multiverse
APT
apt_ubuntu() { apt-get -o "Dir::Etc::sourcelist=$ubuntu_sources" -o Dir::Etc::sourceparts=- "$@"; }
apt_ubuntu update -qq
DEBIAN_FRONTEND=noninteractive apt_ubuntu install -y --no-install-recommends \
  python3 python3-pyqt5 python3-pyqt5.qtsvg pulseaudio pulseaudio-utils \
  libjack-jackd2-0 libasound2 libpulse0 libsndfile1 liblo7 libfluidsynth3 \
  libmagic1 libgl1 libx11-6 libxcursor1 libxext6 libxrandr2 \
  libfreetype6 libfontconfig1 libsdl2-2.0-0 swh-plugins=0.4.17-2
swh_version="$(dpkg-query -W -f='${Version}' swh-plugins)"
[[ "$swh_version" == 0.4.17-2 ]] || { echo 'Unexpected SC4 plugin package version' >&2; exit 1; }
runuser -u qa -- test -r /usr/lib/ladspa/sc4_1882.so

stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
tar -xzf "$archive" -C "$stage"
[[ -f "$stage/opt/swe-gui/app/bin/carla" ]]
[[ -f "$stage/opt/swe-gui/app/share/carla/carla" ]]
printf '%s  %s\n' "$launcher_sha" "$stage/opt/swe-gui/app/bin/carla" | sha256sum --status --check -
printf '%s  %s\n' "$main_sha" "$stage/opt/swe-gui/app/share/carla/carla" | sha256sum --status --check -
install -d -o root -g root -m 0755 "$app_root"
cp -a "$stage/opt/swe-gui/app/." "$app_root/"
chmod -R a+rX "$app_root"
[[ -L /opt/swe-gui/app ]] || ln -s "$app_root" /opt/swe-gui/app
install -m 0755 "$script_dir/launcher.sh" /opt/swe-gui/bin/carla
install -m 0644 "$script_dir/assets/tone.wav" /opt/swe-gui/materials/tone.wav
install -m 0644 "$script_dir/assets/playback.carxp" /opt/swe-gui/materials/playback.carxp
install -d -m 0755 /opt/swe-gui/manuals/carla
tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/carla
chmod -R a+rX /opt/swe-gui/manuals/carla
LD_LIBRARY_PATH="$app_root/lib/carla${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
  ldd "$app_root/lib/carla/libcarla_standalone2.so" > "$build_root/ldd.txt"
! grep -q 'not found' "$build_root/ldd.txt"
version_output="$(runuser -u qa -- env LD_LIBRARY_PATH="$app_root/lib/carla" "$app_root/bin/carla" --version 2>&1)"
[[ "$version_output" == *'Using Carla version 2.6.0-alpha1'* ]] || {
  printf 'Unexpected installed Carla version: %s\n' "$version_output" >&2; exit 1;
}
printf '%s\n' "$version_output" > "$build_root/version.txt"

python3 - "$app_root/install-receipt.json" "$app_root/bin/carla" "$app_root/share/carla/carla" "$pin" "$archive_sha" "$version_output" "$swh_version" <<'PY'
import datetime
import hashlib
import json
from pathlib import Path
import sys

receipt, launcher, main, pin, archive_sha, version_output, swh_version = sys.argv[1:]
hash_file = lambda path: hashlib.sha256(Path(path).read_bytes()).hexdigest()
data = {
    "app": "carla", "build_result": "success", "source_commit": pin,
    "version": version_output.splitlines()[0], "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "build_origin": "bundled build",
    "runtime_archive_sha256": archive_sha, "launcher_sha256": hash_file(launcher),
    "main_python_sha256": hash_file(main), "entrypoint": "/opt/swe-gui/bin/carla",
    "prefix_alias": "/opt/swe-gui/app -> /opt/swe-gui/apps/carla",
    "ladspa_sc4_package": "swh-plugins", "ladspa_sc4_version": swh_version,
}
Path(receipt).write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
PY
chmod 0644 "$app_root/install-receipt.json"
rm -rf -- "$stage"
echo "Installed Carla fixed build $pin"
