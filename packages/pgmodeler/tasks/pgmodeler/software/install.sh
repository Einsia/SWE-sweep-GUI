#!/usr/bin/env bash
set -Eeuo pipefail
umask 077
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/pgmodeler
build_root=/var/lib/swe-gui/build/pgmodeler
archive="$script_dir/assets/fixed-runtime.tar.gz"
archive_sha=11b8694bb903fe69acfa900dc3be58278ef654d73e9503e56a2be918e1fd8dd1
binary_sha=977fb112f43c9da64fd0fe9e66e18c79296d2dbe4b4d9ec8f344c2e30459ce65
pin=a6104f0740cfbecf1c53833a4356959b7cb57c67
[[ "$(id -u)" == 0 ]] || { printf 'install requires root\n' >&2; exit 1; }
[[ -f "$archive" ]] || { printf 'fixed runtime archive missing\n' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 /opt/swe-gui/apps /opt/swe-gui/bin
if [[ -e "$app_root" ]]; then
  [[ -f "$app_root/install-receipt.json" ]] || { printf 'unidentified app directory exists\n' >&2; exit 1; }
  python3 - "$app_root/install-receipt.json" <<'PY'
import json, sys
receipt = json.load(open(sys.argv[1], encoding='utf-8'))
assert receipt['app'] == 'pgmodeler'
assert receipt['source_commit'] == 'a6104f0740cfbecf1c53833a4356959b7cb57c67'
assert receipt['runtime_archive_sha256'] == '11b8694bb903fe69acfa900dc3be58278ef654d73e9503e56a2be918e1fd8dd1'
PY
  printf '%s  %s\n' "$binary_sha" "$app_root/bin/pgmodeler" | sha256sum --status --check -
  [[ -L /opt/swe-gui/app && "$(readlink /opt/swe-gui/app)" == "$app_root" ]] || { printf 'compiled prefix link missing or conflicting\n' >&2; exit 1; }
  install -m 0755 "$script_dir/launcher.sh" /opt/swe-gui/bin/pgmodeler
  exit 0
fi
export DEBIAN_FRONTEND=noninteractive
apt-get -o Dir::Etc::sourceparts=- update -qq
apt-get -o Dir::Etc::sourceparts=- install -y --no-remove --no-install-recommends \
  python3 libpq5 libxml2 libglib2.0-0 libgl1 libopengl0 libegl1 libdbus-1-3 libfontconfig1 libfreetype6 \
  libx11-6 libxext6 libxrender1 libxcb1 libxcb-cursor0 libxcb-xinerama0 \
  libxkbcommon-x11-0 libxcb-keysyms1 libxcb-image0 libxcb-render-util0 \
  libxcb-icccm4 libxcb-randr0 libxcb-shape0 libxcb-xfixes0 libxcb-sync1 libxcb-xinput0
work="$(mktemp -d "$build_root/stage.XXXXXXXX")"
tar -xzf "$archive" -C "$work"
test -x "$work/opt/swe-gui/app/bin/pgmodeler"
test -f "$work/opt/swe-gui/app/samples/demo.dbm"
printf '%s  %s\n' "$binary_sha" "$work/opt/swe-gui/app/bin/pgmodeler" | sha256sum --status --check -
LD_LIBRARY_PATH="$work/opt/swe-gui/app/qt/6.8.3/gcc_64/lib:$work/opt/swe-gui/app/lib/pgmodeler" ldd "$work/opt/swe-gui/app/bin/pgmodeler" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  printf 'unresolved application library; see %s\n' "$build_root/ldd.txt" >&2
  exit 1
fi
if [[ -e /opt/swe-gui/app || -L /opt/swe-gui/app ]]; then
  printf 'compiled prefix path already owned\n' >&2
  exit 1
fi
mv "$work/opt/swe-gui/app" "$app_root"
ln -s "$app_root" /opt/swe-gui/app
install -m 0755 "$script_dir/launcher.sh" /opt/swe-gui/bin/pgmodeler
python3 - "$app_root/install-receipt.json" <<'PY'
import datetime, json, pathlib, sys
path = pathlib.Path(sys.argv[1])
receipt = {
    'app': 'pgmodeler',
    'build_result': 'success',
    'source_commit': 'a6104f0740cfbecf1c53833a4356959b7cb57c67',
    'version': '2.1.0-alpha',
    'qt_version': '6.8.3',
    'runtime_archive_sha256': '11b8694bb903fe69acfa900dc3be58278ef654d73e9503e56a2be918e1fd8dd1',
    'binary_sha256': '977fb112f43c9da64fd0fe9e66e18c79296d2dbe4b4d9ec8f344c2e30459ce65',
    'binary_path': '/opt/swe-gui/apps/pgmodeler/bin/pgmodeler',
    'installed_at_utc': datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
path.write_text(json.dumps(receipt, indent=2) + '\n')
path.chmod(0o644)
PY
rm -r -- "$work"
