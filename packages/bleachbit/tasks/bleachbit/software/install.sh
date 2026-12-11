#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

slug=bleachbit
pin=895433b0370c849f52bdda3f545bd583cfe904d9
archive_sha=8dfd4513a6ef8ddf6a0e200ee1020f020f02dffead4fcfb3828e189167bc48bb
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$script_dir/assets/fixed-runtime.tar.gz"
build_root=/var/lib/swe-gui/build/bleachbit
app_root=/opt/swe-gui/apps/bleachbit
bin_root=/opt/swe-gui/bin

[[ "$(id -u)" == 0 ]] || { echo 'BleachBit install requires root' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 && "$(uname -m)" == x86_64 ]] || {
  echo 'BleachBit fixed runtime requires Ubuntu 22.04 x86_64' >&2; exit 1;
}
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status -c -
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root" /opt/swe-gui/manuals/bleachbit

export DEBIAN_FRONTEND=noninteractive
apt-get -o Dir::Etc::sourceparts=- update -qq
apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  python3 python3-gi python3-gi-cairo python3-cairo python3-chardet \
  python3-psutil gir1.2-gtk-3.0 libgtk-3-0 xdg-utils

work="$(mktemp -d "$build_root/stage.XXXXXXXX")"
tar -xzf "$archive" -C "$work" --no-same-owner
source_root="$work/opt/swe-gui/app"
[[ -x "$source_root/bin/bleachbit" && -d "$source_root/local/lib/python3.10/dist-packages/bleachbit" ]] || {
  echo 'Fixed runtime archive does not contain the expected installed BleachBit tree' >&2; exit 1;
}
cp -a "$source_root/." "$app_root/"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/bleachbit"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/bleachbit-no-psutil"
tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/bleachbit --no-same-owner
chmod -R a+rX "$app_root" /opt/swe-gui/manuals/bleachbit

# The qa account can observe this cross-UID process but cannot create it.
install -d -m 0755 /usr/local/libexec
install -m 0755 /usr/bin/sleep /usr/local/libexec/qasleep13
cat > /etc/systemd/system/swe-sweep-gui-cross-uid-fixture.service <<'UNIT'
[Unit]
Description=SWESweepGUI cross-UID process fixture
After=multi-user.target
[Service]
Type=simple
User=root
ExecStart=/usr/local/libexec/qasleep13 infinity
Restart=always
NoNewPrivileges=yes
ProtectSystem=strict
ProtectHome=yes
[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable --now swe-sweep-gui-cross-uid-fixture.service
systemctl is-active --quiet swe-sweep-gui-cross-uid-fixture.service

PYTHONPATH="$app_root/local/lib/python3.10/dist-packages" \
  python3 -c 'import bleachbit; from bleachbit import Options, Worker; print("BleachBit fixed modules loaded")'
PYTHONPATH="$app_root/local/lib/python3.10/dist-packages" \
  python3 "$app_root/bin/bleachbit" --version > "$build_root/version.txt" 2>&1
grep -Fq '6.0.2' "$build_root/version.txt"
PYTHONPATH="$app_root/local/lib/python3.10/dist-packages" \
  python3 -S "$app_root/bin/bleachbit" --version > "$build_root/version-no-psutil.txt" 2>&1
grep -Fq '6.0.2' "$build_root/version-no-psutil.txt"
python3 -S -c 'import importlib.util; assert importlib.util.find_spec("psutil") is None'

python3 - "$app_root" "$archive_sha" "$pin" "$bin_root/bleachbit" <<'PY'
import datetime
import hashlib
import json
from pathlib import Path
import subprocess
import sys

app_root = Path(sys.argv[1])
entry = app_root / 'bin/bleachbit'
options = app_root / 'local/lib/python3.10/dist-packages/bleachbit/Options.py'
receipt = {
    'app': 'bleachbit', 'status': 'installed', 'build_result': 'success',
    'source_commit': sys.argv[3], 'version': '6.0.2',
    'installed_at_utc': datetime.datetime.now(datetime.timezone.utc).isoformat(),
    'runtime_archive_sha256': sys.argv[2],
    'entry_sha256': hashlib.sha256(entry.read_bytes()).hexdigest(),
    'options_sha256': hashlib.sha256(options.read_bytes()).hexdigest(),
    'launcher_path': sys.argv[4],
    'optional_no_psutil_cli': '/opt/swe-gui/bin/bleachbit-no-psutil',
    'cross_uid_fixture_service': 'swe-sweep-gui-cross-uid-fixture.service',
    'dependency_versions': {
        name: subprocess.check_output(['dpkg-query', '-W', '-f=${Version}', name], text=True).strip()
        for name in ('python3', 'python3-gi', 'python3-cairo', 'python3-chardet',
                     'python3-psutil', 'gir1.2-gtk-3.0', 'libgtk-3-0')
    },
}
(app_root / 'install-receipt.json').write_text(json.dumps(receipt, indent=2) + '\n', encoding='utf-8')
PY
chmod 0644 "$app_root/install-receipt.json"
rm -rf -- "$work"

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/bleachbit
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
