#!/usr/bin/env bash
set -Eeuo pipefail
umask 077
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/milkytracker
runtime_root=/opt/swe-gui/apps/milkytracker/runtime
bin_root=/opt/swe-gui/bin
[[ "$(id -u)" == 0 ]] || { echo 'Installation requires root' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 && "$(uname -m)" == x86_64 ]] || {
  echo 'This payload requires Ubuntu 22.04 x86_64' >&2; exit 1;
}
printf '%s  %s\n' 'eb47cf95b8d5343a0c1906f3a31d3596fc374091e3024457447b9efb20a3141e' "$script_dir/assets/runtime-linux-x86_64.tar.gz" | sha256sum --status --check -
apt-get -o Dir::Etc::sourceparts=- update -qq
DEBIAN_FRONTEND=noninteractive apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends libsdl2-2.0-0 libasound2 libjack-jackd2-0 libpulse0 zlib1g libzzip-0-13 liblhasa0 librtmidi6 libstdc++6
install -d -o root -g root -m 0755 "$app_root" "$runtime_root" "$bin_root"
tar -xzf "$script_dir/assets/runtime-linux-x86_64.tar.gz" -C "$runtime_root" --strip-components=1 --no-same-owner --no-same-permissions
chown -R root:root "$runtime_root"
chmod -R u=rwX,go=rX "$runtime_root"
printf '%s  %s\n' 'f36bc0dbddd8fd8ef54f9c8a32b10063cfe2e0a2e0d9cb56502cfe668cf2b187' "$runtime_root/bin/milkycli" | sha256sum --status --check -
printf '%s  %s\n' '2a8d267129ff5209e000c0ec2b9454647645dc594b838f378b8dcea696fa216e' "$runtime_root/bin/milkytracker" | sha256sum --status --check -
# The retained build may resolve installed data at its original prefix.
if [[ -e /opt/swe-gui/app || -L /opt/swe-gui/app ]]; then
  [[ "$(readlink -f /opt/swe-gui/app)" == "$runtime_root" ]] || {
    echo '/opt/swe-gui/app belongs to a different runtime' >&2; exit 1;
  }
else
  ln -s "$runtime_root" /opt/swe-gui/app
fi
install -m 0755 "$script_dir/launcher.sh" "$bin_root/milkytracker"
install -d -o root -g root -m 0755 /opt/swe-gui/manuals/milkytracker
tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/milkytracker --no-same-owner --no-same-permissions
chmod -R a+rX /opt/swe-gui/manuals/milkytracker
LD_LIBRARY_PATH="$runtime_root/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" ldd "$runtime_root/bin/milkytracker" > "$app_root/runtime-ldd.txt"
! grep -q 'not found' "$app_root/runtime-ldd.txt"
test -x "$runtime_root/bin/milkycli"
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
fixture_destination=/opt/swe-gui/fixtures/milkytracker
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
