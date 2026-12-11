#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/ganttproject
app_root=/opt/swe-gui/apps/ganttproject
bin_root=/opt/swe-gui/bin
runtime_archive="$script_dir/assets/public-runtime-bundle.tar.gz"
runtime_sha=6b655a985f61953c3848f23aab5282fba8dcd22df97174732145d7e63ae8e004
source_commit=522cbe9b1519c118ded5d5c18711c7b46cffbb67

[[ "$(id -u)" == 0 ]] || { echo 'Install requires root' >&2; exit 1; }
[[ -f "$runtime_archive" && -f "$script_dir/assets/sample.gan" ]] || { echo 'Missing frozen assets' >&2; exit 1; }
printf '%s  %s\n' "$runtime_sha" "$runtime_archive" | sha256sum --check --status
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root" /opt/swe-gui/materials/ganttproject

if [[ ! -x "$app_root/ganttproject" || ! -x "$app_root/jdk/bin/java" ]]; then
  stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
  tar -xzf "$runtime_archive" -C "$stage" --no-same-owner
  [[ -x "$stage/opt/swe-gui/app/ganttproject" && -x "$stage/opt/swe-gui/app/jdk/bin/java" ]] || {
    echo 'Frozen runtime is incomplete' >&2; exit 1;
  }
  cp -a "$stage/opt/swe-gui/app/." "$app_root/"
  chmod -R a+rX "$app_root"
  rm -rf -- "$stage"
fi
install -m 0755 "$script_dir/launcher.sh" "$bin_root/ganttproject"
install -m 0644 "$script_dir/assets/sample.gan" /opt/swe-gui/materials/ganttproject/sample.gan
"$app_root/jdk/bin/java" -version > "$build_root/java-version.log" 2>&1
[[ -f "$app_root/eclipsito.jar" ]] || { echo 'GanttProject runtime JAR missing' >&2; exit 1; }

python3 - "$app_root/install-receipt.json" "$runtime_sha" "$source_commit" <<'PY'
import datetime
import json
from pathlib import Path
import sys

path = Path(sys.argv[1])
receipt = {
    "app": "ganttproject",
    "build_result": "success",
    "source_commit": sys.argv[3],
    "version": "3.4.3396",
    "public_runtime_sha256": sys.argv[2],
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "entrypoint": "/opt/swe-gui/bin/ganttproject",
}
path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
path.chmod(0o644)
PY

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/ganttproject
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES

# BEGIN OPTIONAL DEPENDENCIES
dependency_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
dependency_archive="$dependency_script_dir/dependencies/webdav-python310-offline.tar.gz"
dependency_manifest="$dependency_script_dir/dependencies/webdav-python310-offline.manifest.json"
/usr/bin/python3 -c 'import platform,sys; assert sys.implementation.name == "cpython" and sys.version_info[:2] == (3,10) and platform.machine() == "x86_64", "Offline WebDAV dependencies require CPython3.10 x86_64"'
printf '%s  %s\n' '89bc765c573d6ae54f6aee63505cdcae96df229402ea14920e20c5479b67ffd4' "$dependency_archive" | sha256sum --check --status
printf '%s  %s\n' '3d2c77f1518678f4cd8ae3e18989359061e5c7b65af23ffd59e6d647c652794e' "$dependency_manifest" | sha256sum --check --status
install -d -o root -g root -m 0755 /opt/swe-gui/deps/ganttproject-webdav-python310
tar --extract --gzip --file="$dependency_archive" --strip-components=1 --no-same-owner --same-permissions --directory=/opt/swe-gui/deps/ganttproject-webdav-python310
chown -R root:root /opt/swe-gui/deps/ganttproject-webdav-python310
/usr/bin/python3 - "$dependency_manifest" /opt/swe-gui/deps/ganttproject-webdav-python310 <<'PY_VERIFY'
import hashlib, json, os, stat, sys
from pathlib import Path, PurePosixPath
manifest = json.loads(Path(sys.argv[1]).read_text())
root = Path(sys.argv[2])
expected = {}
for entry in manifest['files']:
    rel = PurePosixPath(entry['path'])
    if rel.is_absolute() or '..' in rel.parts or rel.as_posix() != entry['path'] or not rel.parts:
        raise SystemExit('Unsafe dependency manifest path: ' + entry['path'])
    if rel.as_posix() in expected:
        raise SystemExit('Duplicate dependency manifest path: ' + rel.as_posix())
    expected[rel.as_posix()] = entry
actual = set()
for directory, dirs, names in os.walk(root, followlinks=False):
    directory = Path(directory)
    mode = directory.lstat()
    if not stat.S_ISDIR(mode.st_mode) or stat.S_IMODE(mode.st_mode) != 0o755:
        raise SystemExit('Dependency directory mode/type mismatch: ' + str(directory))
    for name in dirs:
        path = directory / name
        if path.is_symlink():
            raise SystemExit('Unexpected dependency symlink: ' + str(path))
    for name in names:
        path = directory / name
        rel = path.relative_to(root).as_posix()
        mode = path.lstat()
        entry = expected.get(rel)
        if not entry or not stat.S_ISREG(mode.st_mode):
            raise SystemExit('Unexpected dependency file/type: ' + rel)
        if stat.S_IMODE(mode.st_mode) != int(entry['mode'], 8) or mode.st_size != entry['bytes']:
            raise SystemExit('Dependency mode/size mismatch: ' + rel)
        if hashlib.sha256(path.read_bytes()).hexdigest() != entry['sha256']:
            raise SystemExit('Dependency SHA mismatch: ' + rel)
        actual.add(rel)
if actual != set(expected):
    raise SystemExit('Dependency manifest file set mismatch')
print('Verified offline dependency manifest:', len(actual), 'files')
PY_VERIFY
test -r /opt/swe-gui/deps/ganttproject-webdav-python310/wsgidav/server/server_cli.py
test -r /opt/swe-gui/deps/ganttproject-webdav-python310/cheroot/wsgi.py
test -r /opt/swe-gui/deps/ganttproject-webdav-python310/bin/wsgidav
# END OPTIONAL DEPENDENCIES
