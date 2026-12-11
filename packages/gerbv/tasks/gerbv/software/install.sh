#!/usr/bin/env bash
set -Eeuo pipefail
umask 077
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/gerbv
runtime_root=/opt/swe-gui/apps/gerbv
bin_root=/opt/swe-gui/bin
[[ "$(id -u)" == 0 ]] || { echo 'Installation requires root' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 && "$(uname -m)" == x86_64 ]] || {
  echo 'This payload requires Ubuntu 22.04 x86_64' >&2; exit 1;
}
printf '%s  %s\n' '5dc4b64c3e69af05745434a888234ab3a6ae46a9d7c90b816de7e335f3e29aae' "$script_dir/assets/runtime-linux-x86_64.tar.gz" | sha256sum --status --check -
apt-get -o Dir::Etc::sourceparts=- update -qq
DEBIAN_FRONTEND=noninteractive apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends libgtk2.0-0 libglib2.0-0 libcairo2 libgdk-pixbuf-2.0-0 libstdc++6
install -d -o root -g root -m 0755 "$app_root" "$runtime_root" "$bin_root"
tar -xzf "$script_dir/assets/runtime-linux-x86_64.tar.gz" -C "$runtime_root" --strip-components=1 --no-same-owner --no-same-permissions
chown -R root:root "$runtime_root"
chmod -R u=rwX,go=rX "$runtime_root"
printf '%s  %s\n' 'acbe6f5823d8a86e4956ec4533cb19fef5c721d58f201d297ace6969ed625f43' "$runtime_root/bin/gerbv" | sha256sum --status --check -
# The retained build may resolve installed data at its original prefix.
if [[ -e /opt/swe-gui/app || -L /opt/swe-gui/app ]]; then
  [[ "$(readlink -f /opt/swe-gui/app)" == "$runtime_root" ]] || {
    echo '/opt/swe-gui/app belongs to a different runtime' >&2; exit 1;
  }
else
  ln -s "$runtime_root" /opt/swe-gui/app
fi
install -m 0755 "$script_dir/launcher.sh" "$bin_root/gerbv"
install -d -o root -g root -m 0755 /opt/swe-gui/manuals/gerbv
tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/gerbv --no-same-owner --no-same-permissions
chmod -R a+rX /opt/swe-gui/manuals/gerbv
LD_LIBRARY_PATH="$runtime_root/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" ldd "$runtime_root/bin/gerbv" > "$app_root/runtime-ldd.txt"
! grep -q 'not found' "$app_root/runtime-ldd.txt"
version_output="$("$bin_root/gerbv" --version)"
[[ "${version_output%%$'\n'*}" == "gerbv version v2.13.0" ]]
python3 - "$script_dir/runtime-provenance.json" "$app_root/install-receipt.json" "$runtime_root" <<'RECEIPT'
import datetime, hashlib, json, pathlib, subprocess, sys
provenance = json.loads(pathlib.Path(sys.argv[1]).read_text())
root = pathlib.Path(sys.argv[3])
for name, digest in provenance['binary_sha256'].items():
    assert hashlib.sha256((root / name).read_bytes()).hexdigest() == digest
record = {
    'app': provenance['app'], 'status': 'installed', 'build_result': 'success',
    'install_mode': 'runtime-bundle', 'source_commit': provenance['source_commit'],
    'version': provenance['version'], 'runtime_archive_sha256': provenance['runtime_archive_sha256'],
    'source_archive_sha256': provenance['source_archive_sha256'],
    'entrypoint': '/opt/swe-gui/bin/' + provenance['app'],
    'launcher_path': '/opt/swe-gui/bin/' + provenance['app'],
    'launcher_sha256': hashlib.sha256(pathlib.Path('/opt/swe-gui/bin/' + provenance['app']).read_bytes()).hexdigest(),
    'binary_path': str(root / ('bin/' + provenance['app'])),
    'binary_sha256': provenance['binary_sha256']['bin/' + provenance['app']],
        'runtime_dependency_alignment': 'system_packages_require_fresh_guest_validation',
    'installed_at_utc': datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
record['runtime_dependency_versions'] = subprocess.check_output(
    ['dpkg-query', '-W', '-f=${binary:Package}\t${Version}\n', *provenance['runtime_packages']], text=True).splitlines()
if 'bin/milkycli' in provenance['binary_sha256']:
    record['cli_binary_sha256'] = provenance['binary_sha256']['bin/milkycli']
pathlib.Path(sys.argv[2]).write_text(json.dumps(record, indent=2) + '\n')
RECEIPT
chmod 0644 "$app_root/install-receipt.json" "$app_root/runtime-ldd.txt"

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/gerbv
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
