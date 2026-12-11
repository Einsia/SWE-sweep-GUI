#!/usr/bin/env bash
set -Eeuo pipefail
umask 077
software_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$software_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=3614ad4d164b5be0bce9b15df4eff1b207af6c1ed29a06668af3532309c3d90e
pin=40a2058a9b8173438af6802643d3cd48b594b31f
app_root=/opt/swe-gui/apps/openshot
build_prefix=/opt/swe-gui/app
build_root=/var/lib/swe-gui/build/openshot
launcher=/opt/swe-gui/bin/openshot

[[ "$(id -u)" == 0 ]] || { echo 'OpenShot installer requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'OpenShot package requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'OpenShot package requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 /opt/swe-gui/apps /opt/swe-gui/bin
ubuntu_sources="$build_root/ubuntu-jammy.list"
cat > "$ubuntu_sources" <<'APT'
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy-updates main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://security.ubuntu.com/ubuntu/ jammy-security main restricted universe multiverse
APT
apt_ubuntu() { apt-get -o "Dir::Etc::sourcelist=$ubuntu_sources" -o Dir::Etc::sourceparts=- "$@"; }

if [[ -f "$app_root/install-receipt.json" && -x "$launcher" && -L "$build_prefix" && "$(readlink "$build_prefix")" == "$app_root" ]] &&
   python3 - "$app_root/install-receipt.json" "$pin" "$archive_sha" <<'PY'
import json,sys
try:
    receipt=json.load(open(sys.argv[1], encoding='utf-8'))
    good=receipt.get('source_commit')==sys.argv[2] and receipt.get('runtime_archive_sha256')==sys.argv[3] and receipt.get('build_result')=='success'
except (OSError, ValueError):
    good=False
sys.exit(0 if good else 1)
PY
then
  echo 'Fixed OpenShot runtime already installed'
  exit 0
fi

DEBIAN_FRONTEND=noninteractive apt_ubuntu update -qq
DEBIAN_FRONTEND=noninteractive apt_ubuntu install -y --no-install-recommends \
  python3-pyqt5 python3-pyqt5.qtsvg python3-pyqt5.qtopengl \
  python3-pyqt5.qtwebengine python3-pyqt5.qtmultimedia python3-xdg \
  python3-requests python3-certifi python3-defusedxml python3-distro \
  python3-numpy python3-pil python3-opengl libasound2 libgl1 libavcodec58 \
  libavdevice58 libavformat58 libavutil56 libswscale5 libswresample3 \
  libjsoncpp25 libbabl-0.1-0 libgomp1 libpython3.10 zlib1g

stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
tar -xzf "$archive" -C "$stage" --no-same-owner
source_root="$stage/opt/swe-gui/app"
[[ -f "$source_root/openshot_qt/launch.py" && -f "$source_root/lib/libopenshot.so.1.0.1" ]] || {
  echo 'Frozen OpenShot archive is incomplete' >&2; exit 1;
}
[[ ! -e "$app_root" ]] || { echo "Existing $app_root has no matching receipt; inspect manually" >&2; exit 1; }
[[ ! -e "$build_prefix" && ! -L "$build_prefix" ]] || { echo "Existing $build_prefix is not owned by this install; inspect manually" >&2; exit 1; }
install -d -o root -g root -m 0755 "$app_root"
cp -a "$source_root/." "$app_root/"
# The frozen native libraries retain their original build-prefix search path.
ln -s "$app_root" "$build_prefix"
install -o root -g root -m 0755 "$software_dir/launcher.sh" "$launcher"
python3 - "$app_root/install-receipt.json" "$pin" "$archive_sha" <<'PY'
from datetime import datetime,timezone
import json,sys
from pathlib import Path
path=Path(sys.argv[1])
record={
    'app':'openshot', 'status':'installed', 'build_result':'success',
    'source_commit':sys.argv[2], 'version':'4.0.1',
    'libopenshot_version':'1.0.1',
    'libopenshot_commit':'0fbacca9d54a07982a2a000de5625d8526d45664',
    'libopenshot_audio_commit':'b4b8cc7779694d75df034ef4a370a8083b07e243',
    'runtime_archive_sha256':sys.argv[3],
    'build_source':'bundled build',
    'installed_at_utc':datetime.now(timezone.utc).isoformat()
}
path.write_text(json.dumps(record,indent=2)+'\n',encoding='utf-8')
path.chmod(0o644)
PY
echo 'Fixed OpenShot runtime installed; GUI launch remains to be tested'
