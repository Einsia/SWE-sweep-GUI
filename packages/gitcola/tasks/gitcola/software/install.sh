#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/gitcola
app_root=/opt/swe-gui/apps/gitcola
bin_root=/opt/swe-gui/bin
manual_root=/opt/swe-gui/manuals/gitcola
pin=f2108bb2b317de67d07febe89be2128ce1e25020
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=ffe447abdfb6744a6ebda5bb0dd88ea563827448bfb7ee374b2a4eb9747c1ae8

fail() { printf 'Git Cola install: %s\n' "$*" >&2; exit 1; }
[[ "$(id -u)" == 0 ]] || fail 'root required'
[[ "$(uname -m)" == x86_64 ]] || fail 'x86_64 required'
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || fail 'Ubuntu 22.04 required'
[[ -f "$archive" && -f "$script_dir/manuals.tar.gz" ]] || fail 'frozen assets missing'
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check - || fail 'runtime archive mismatch'

if [[ -e "$app_root" ]]; then
  if [[ -f "$app_root/install-receipt.json" ]] && python3 - "$app_root/install-receipt.json" "$pin" <<'PY'
import json, sys
receipt = json.load(open(sys.argv[1], encoding='utf-8'))
assert receipt['source_commit'] == sys.argv[2] and receipt['build_result'] == 'success'
PY
  then
    printf 'Git Cola already installed at %s\n' "$pin"
    exit 0
  fi
  fail "existing $app_root has no matching receipt; inspect it before retrying"
fi

install -d -o root -g root -m 0700 "$build_root"
export DEBIAN_FRONTEND=noninteractive
apt-get -o Dir::Etc::sourceparts=- update -qq
apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  git python3 python3-qtpy python3-pyqt5 python3-pyqt5.qtsvg python3-pil

stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
tar -xzf "$archive" -C "$stage"
source_root="$stage/opt/swe-gui/app"
[[ -f "$source_root/lib/python3.10/site-packages/cola/_version.py" \
   && -x "$source_root/bin/git-cola" ]] || fail 'runtime archive layout mismatch'
install -d -o root -g root -m 0755 "$app_root" "$bin_root" "$manual_root"
cp -a "$source_root/bin" "$source_root/lib" "$app_root/"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/gitcola"
tar -xzf "$script_dir/manuals.tar.gz" -C "$manual_root"
chmod -R a+rX "$app_root" "$manual_root"

PYTHONPATH="$app_root/lib/python3.10/site-packages" python3 - "$app_root" "$bin_root/gitcola" "$pin" "$archive_sha" <<'PY'
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import sys
import cola._version
import qtpy
from cola.main import main
from PyQt5.QtCore import QT_VERSION_STR, PYQT_VERSION_STR

app_root, launcher = map(Path, sys.argv[1:3])
pin, archive_sha = sys.argv[3:5]
if cola._version.VERSION != '4.19.0':
    raise SystemExit('runtime version differs from the pinned build')
git_version = __import__('subprocess').check_output(['git', '--version'], text=True).strip()
if (sys.version_info[:3] != (3, 10, 12) or QT_VERSION_STR != '5.15.3'
        or PYQT_VERSION_STR != '5.15.6' or git_version != 'git version 2.34.1'):
    raise SystemExit('installed Python/Qt/PyQt/Git versions differ from the required fixed environment')
entry = app_root / 'bin/git-cola'
receipt = {
    'app': 'gitcola', 'build_result': 'success', 'source_commit': pin,
    'version': cola._version.VERSION, 'runtime_archive_sha256': archive_sha,
    'entrypoint_sha256': hashlib.sha256(entry.read_bytes()).hexdigest(),
    'launcher_sha256': hashlib.sha256(launcher.read_bytes()).hexdigest(),
    'python_version': sys.version.split()[0], 'qt_version': QT_VERSION_STR,
    'pyqt_version': PYQT_VERSION_STR, 'qtpy_version': qtpy.__version__,
    'git_version': git_version,
    'installed_at_utc': datetime.now(timezone.utc).isoformat()
}
(app_root / 'install-receipt.json').write_text(json.dumps(receipt, indent=2) + '\n')
PY
chmod 0644 "$app_root/install-receipt.json"
rm -rf -- "$stage"
printf 'Git Cola installed from fixed archive at %s\n' "$pin"
