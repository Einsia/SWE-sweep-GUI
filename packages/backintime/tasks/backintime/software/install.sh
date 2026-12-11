#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

slug=backintime
pin=3782b3d88be0f65511dfa488fac6b2570bc23d62
archive_sha=8fd940cd5b4ca71eb78281504dcfd3306156fb29c6ac08a2493450b8ca7f9dbd
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
runtime_root=/opt/swe-gui/app
app_root=/opt/swe-gui/apps/backintime
bin_root=/opt/swe-gui/bin
build_root=/var/lib/swe-gui/build/backintime

die() { printf 'Back In Time install: %s\n' "$*" >&2; exit 1; }
[[ "$(id -u)" == 0 ]] || die 'root required'
[[ "$(uname -m)" == x86_64 ]] || die 'x86_64 required'
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || die 'Ubuntu 22.04 required'
[[ -f "$archive" ]] || die 'fixed runtime bundle missing'
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check - \
  || die 'fixed runtime bundle identity mismatch'

if [[ -e "$app_root/install-receipt.json" ]]; then
  python3 - "$app_root/install-receipt.json" "$pin" "$archive_sha" <<'PY'
import json
import sys
with open(sys.argv[1], encoding="utf-8") as stream:
    receipt = json.load(stream)
if receipt.get("source_commit") != sys.argv[2] or receipt.get("runtime_archive_sha256") != sys.argv[3]:
    raise SystemExit("existing installation has another identity")
PY
  [[ -x "$bin_root/$slug" && -x "$bin_root/$slug-cli" && -x "$app_root/private-bin/backintime" ]] || die 'matching receipt but missing launcher'
  exit 0
fi

[[ ! -e "$runtime_root" && ! -L "$runtime_root" ]] || die 'runtime destination already occupied'
[[ ! -e "$app_root" && ! -L "$app_root" ]] || die 'app destination already occupied'
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 /opt/swe-gui/apps "$bin_root"

export DEBIAN_FRONTEND=noninteractive
ubuntu_sources="$build_root/ubuntu-sources.list"
[[ -r /usr/share/keyrings/ubuntu-archive-keyring.gpg ]] || die 'Ubuntu archive keyring missing'
cat > "$ubuntu_sources" <<'APT'
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy-updates main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://security.ubuntu.com/ubuntu/ jammy-security main restricted universe multiverse
APT
apt_ubuntu() { apt-get -o "Dir::Etc::sourcelist=$ubuntu_sources" -o Dir::Etc::sourceparts=- "$@"; }
apt_ubuntu update
apt_ubuntu install -y --no-install-recommends \
  python3 rsync cron openssh-client sshfs gocryptfs x11-utils libgl1 libegl1 \
  libopengl0 libxkbcommon-x11-0 libxcb-cursor0 libxcb-xinerama0 \
  libxcb-icccm4 libxcb-keysyms1 libdbus-1-3 libglib2.0-0

# The frozen Python environment contains absolute /opt/swe-gui/app paths.
tar -xzf "$archive" -C / --no-same-owner
[[ -x "$runtime_root/venv/bin/python" ]] || die 'frozen Python environment missing'
[[ -f "$runtime_root/runtime/common/backintime.py" ]] || die 'CLI module missing'
[[ -f "$runtime_root/runtime/qt/app.py" ]] || die 'GUI module missing'
[[ "$(cat "$runtime_root/runtime/VERSION")" == 2.0.0-dev ]] || die 'unexpected version'
ln -s "$runtime_root" "$app_root"
install -o root -g root -m 0755 "$script_dir/launcher.sh" "$bin_root/$slug"
install -o root -g root -m 0755 "$script_dir/cli.sh" "$bin_root/$slug-cli"
install -d -o root -g root -m 0755 "$app_root/private-bin"
install -o root -g root -m 0755 "$script_dir/cli.sh" "$app_root/private-bin/backintime"

python3 - "$app_root/install-receipt.json" "$pin" "$archive_sha" <<'PY'
import datetime
import hashlib
import json
from pathlib import Path
import sys

receipt_path = Path(sys.argv[1])
runtime = Path("/opt/swe-gui/app/runtime")
def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()
receipt = {
    "app": "backintime",
    "build_result": "success",
    "source_commit": sys.argv[2],
    "version": (runtime / "VERSION").read_text(encoding="utf-8").strip(),
    "runtime_archive_sha256": sys.argv[3],
    "common_backintime_sha256": digest(runtime / "common/backintime.py"),
    "qt_app_sha256": digest(runtime / "qt/app.py"),
    "entrypoint": "/opt/swe-gui/bin/backintime",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "build_origin": "reconciled fixed-pin public runtime bundle"
}
receipt_path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
receipt_path.chmod(0o644)
PY
