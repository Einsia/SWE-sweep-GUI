#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$script_dir/assets/fixed-runtime.tar.gz"
archive_sha=98c85894ef9ca9dc341c81057274294e7af934c5306f6fa3e7c665b9faafba8b
ftp_deb="$script_dir/assets/python3-pyftpdlib_1.5.4-2build1_all.deb"
ftp_deb_sha=9328c9eb2b2f85c54efbf0cbecb8348b6c6b4ac02e6b608fa290700192f62909
source_commit=82ac90db7685d6be54949a975f5850e8cdd64962
build_root=/var/lib/swe-gui/build/koreader
app_root=/opt/swe-gui/apps/koreader
bin_root=/opt/swe-gui/bin

[[ "$(id -u)" == 0 ]] || { echo 'KOReader installer requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'KOReader package requires x86_64' >&2; exit 1; }
source /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || {
  echo 'KOReader package requires Ubuntu 22.04' >&2; exit 1;
}
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --check --status
printf '%s  %s\n' "$ftp_deb_sha" "$ftp_deb" | sha256sum --check --status

apt_ubuntu() {
  apt-get -o Dir::Etc::sourcelist=/etc/apt/sources.list -o Dir::Etc::sourceparts=- "$@"
}
apt_ubuntu update -qq
DEBIAN_FRONTEND=noninteractive apt_ubuntu install -y --no-install-recommends \
  ca-certificates curl libc6 libcurl4 libssl3 libsqlite3-0 libsdl2-2.0-0 \
  libx11-6 libxcursor1 libxext6 libxi6 libxrandr2 libxss1 libxtst6 \
  libxkbcommon0 libasound2 fontconfig fonts-dejavu-core python3 openssl
dpkg -i -- "$ftp_deb"
[[ "$(dpkg-query -W -f='${Version}' python3-pyftpdlib)" == 1.5.4-2build1 ]] || {
  echo 'Offline FTP dependency version mismatch' >&2; exit 1;
}

stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
tar -xzf "$archive" -C "$stage" opt/swe-gui/app
[[ -x "$stage/opt/swe-gui/app/koreader.sh" && -x "$stage/opt/swe-gui/app/luajit" ]] || {
  echo 'Fixed runtime archive lacks its executable' >&2; exit 1;
}
private_spec="$(mktemp -d "$build_root/spec.XXXXXXXX")"
mv "$stage/opt/swe-gui/app/spec" "$private_spec/upstream"
install -d -m 0755 "$app_root/runtime"
if [[ -e "$app_root/runtime/spec" || -L "$app_root/runtime/spec" ]]; then
  mv "$app_root/runtime/spec" "$private_spec/previous-public"
fi
cp -a "$stage/opt/swe-gui/app/." "$app_root/runtime/"
[[ ! -e "$app_root/runtime/spec" && ! -L "$app_root/runtime/spec" ]] || {
  echo 'Upstream spec tree reached the public runtime' >&2; exit 1;
}
chown -R root:root "$app_root/runtime"
chmod -R a+rX "$app_root/runtime"
install -d -m 1777 "$app_root/runtime/cache"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/koreader"
install -m 0644 "$script_dir/local-services.py" "$app_root/local-services.py"
install -m 0644 "$script_dir/local-services.md" "$app_root/local-services.md"
python3 - <<'PY'
from pathlib import Path

hosts = Path('/etc/hosts')
entries = [line.split('#', 1)[0].split() for line in hosts.read_text().splitlines()]
matches = [entry[0] for entry in entries if len(entry) > 1 and 'qa-connect.test' in entry[1:]]
if any(address != '127.0.0.1' for address in matches):
    raise SystemExit('qa-connect.test already maps outside 127.0.0.1')
if not matches:
    with hosts.open('a') as stream:
        stream.write('127.0.0.1 qa-connect.test\n')
PY

python3 - "$app_root/install-receipt.json" "$app_root/runtime" "$bin_root/koreader" "$archive_sha" "$source_commit" <<'PY'
import datetime
import hashlib
import json
from pathlib import Path
import sys

receipt, runtime, launcher = map(Path, sys.argv[1:4])
archive_sha, commit = sys.argv[4:6]
def digest(path):
    h = hashlib.sha256()
    with path.open('rb') as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b''):
            h.update(block)
    return h.hexdigest()
record = {
    'app': 'koreader', 'build_result': 'success', 'status': 'installed',
    'source_commit': commit, 'version': commit + ' (desktop emulator build)',
    'runtime_archive_sha256': archive_sha,
    'installed_at_utc': datetime.datetime.now(datetime.timezone.utc).isoformat(),
    'runtime_reader_sha256': digest(runtime / 'reader.lua'),
    'runtime_luajit_sha256': digest(runtime / 'luajit'),
    'launcher_sha256': digest(launcher), 'entrypoint': str(launcher),
    'local_services_pyftpdlib_version': '1.5.4-2build1',
    'local_services_ports': [18427, 18428, 18499, *range(18500, 18517)],
}
receipt.write_text(json.dumps(record, indent=2) + '\n', encoding='utf-8')
PY
chmod 0644 "$app_root/install-receipt.json"
echo "KOReader installed at fixed commit $source_commit"

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/koreader
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
