#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source_commit=feb57a512b51d7eec11a1edb46e00897528e7aa9
build_root=/var/lib/swe-gui/build/slicer
app_root=/opt/swe-gui/apps/slicer
bin_root=/opt/swe-gui/bin

die() { printf '3D Slicer install: %s\n' "$*" >&2; exit 1; }
[[ "$(id -u)" == 0 ]] || die 'run as root'
[[ "$(uname -m)" == x86_64 ]] || die 'requires x86_64'
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || die 'requires Ubuntu 22.04'

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/slicer
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES

# BEGIN OPTIONAL DEPENDENCIES
apt-get -o Dir::Etc::sourceparts=- update
DEBIAN_FRONTEND=noninteractive apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends libqt5sql5-sqlite
test -f /usr/lib/x86_64-linux-gnu/qt5/plugins/sqldrivers/libqsqlite.so
# END OPTIONAL DEPENDENCIES
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
install -d -o root -g root -m 0755 /opt/swe-gui/materials/slicer
install -m 0644 "$script_dir/assets/sample.nrrd" /opt/swe-gui/materials/slicer/sample.nrrd

python3 - "$script_dir" <<'VERIFY'
import hashlib, json, pathlib, sys, tarfile
root = pathlib.Path(sys.argv[1])
meta = json.loads((root / 'runtime-payload.json').read_text())
assert meta['source_commit'] == 'feb57a512b51d7eec11a1edb46e00897528e7aa9'
archive = root / meta['runtime_archive']
h = hashlib.sha256()
with archive.open('rb') as stream:
    for chunk in iter(lambda: stream.read(4 * 1024 * 1024), b''):
        h.update(chunk)
assert h.hexdigest() == meta['runtime_archive_sha256'], 'runtime payload checksum mismatch'
with tarfile.open(archive, 'r:gz') as package:
    for member in package:
        path = pathlib.PurePosixPath(member.name)
        assert not path.is_absolute() and '..' not in path.parts
        assert path.parts and path.parts[0] == 'runtime'
        assert member.isdir() or member.isfile() or member.issym() or member.islnk()
        if member.issym() or member.islnk():
            target = pathlib.PurePosixPath(member.linkname)
            assert not target.is_absolute() and '..' not in target.parts
VERIFY
export DEBIAN_FRONTEND=noninteractive
apt-get -o Dir::Etc::sourceparts=- update
apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  ca-certificates libqt5core5a libqt5gui5 libqt5widgets5 libqt5network5 \
  libqt5opengl5 libqt5x11extras5 libqt5multimedia5 libqt5multimediawidgets5 \
  libqt5svg5 libqt5webengine5 libqt5webenginewidgets5 libqt5webchannel5 \
  libqt5quick5 libqt5quickwidgets5 libqt5qml5 libqt5qmlmodels5 \
  libqt5xml5 libqt5xmlpatterns5 libqt5printsupport5 libqt5sql5-sqlite \
  libqt5script5 libqt5scripttools5 libqt5designer5 \
  libxt6 libssl3 libglu1-mesa libgl1 libnss3 libasound2 libpulse0

tar -xzf "$script_dir/assets/slicer-runtime.tar.gz" -C "$app_root" \
  --no-same-owner --no-same-permissions
chmod -R a+rX "$app_root/runtime"
chown -R root:root "$app_root/runtime"
ln -sfn "$app_root/runtime/Slicer" "$app_root/Slicer"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/slicer"
python3 - "$script_dir/runtime-payload.json" "$app_root" <<'BINARY'
import hashlib, json, pathlib, sys
meta = json.loads(pathlib.Path(sys.argv[1]).read_text())
root = pathlib.Path(sys.argv[2])
for rel, key in [('runtime/Slicer', 'launcher_sha256'), ('runtime/bin/SlicerApp-real', 'binary_sha256')]:
    assert hashlib.sha256((root / rel).read_bytes()).hexdigest() == meta[key], rel + ' checksum mismatch'
BINARY
version="$(QT_QPA_PLATFORM=offscreen timeout 30 "$app_root/runtime/Slicer" --version 2>&1)" || die 'installed Slicer version query failed'
[[ "$version" == *'5.13.0-2026-11-04'* ]] || die 'unexpected Slicer version'
python3 - "$app_root/install-receipt.json" "$script_dir/runtime-payload.json" "$app_root" "$version" <<'RECEIPT'
import datetime, json, pathlib, sys
out, meta_file, app, version = sys.argv[1:]
meta = json.loads(pathlib.Path(meta_file).read_text())
receipt = {'app': 'slicer', 'build_result': 'success', 'source_commit': meta['source_commit'],
           'version': version, 'binary_path': app + '/runtime/Slicer',
           'binary_sha256': meta['launcher_sha256'], 'application_binary_sha256': meta['binary_sha256'],
           'install_mode': 'runtime-bundle', 'runtime_archive_sha256': meta['runtime_archive_sha256'],
           'build_config': 'prebuilt official SuperBuild runtime components',
           'installed_at_utc': datetime.datetime.now(datetime.timezone.utc).isoformat()}
pathlib.Path(out).write_text(json.dumps(receipt, indent=2) + '\n')
RECEIPT
chmod 0644 "$app_root/install-receipt.json"
