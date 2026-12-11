#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
slug=cqeditor
pin=06648c3f17a1ea74af3f757a5d4a62bbfd0ebb6b
app_root=/opt/swe-gui/apps/cqeditor
build_root=/var/lib/swe-gui/build/cqeditor
bundle="$script_dir/assets/public-runtime-bundle.tar.gz"
bundle_sha=239d4ae19287b024d995b76979bc0a255dab320ca891fa0478924f6fbbd54aac
receipt_sha=785e2ecc9d72ae866bb9c03046727a4df87c950de919e4beefd0b7f0ebb40379

[[ "$(id -u)" == 0 ]] || { echo 'CQ-editor install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'CQ-editor requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'CQ-editor requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$bundle_sha" "$bundle" | sha256sum --status --check -
printf '%s  %s\n' "$receipt_sha" "$script_dir/assets/build-receipt-public.json" | sha256sum --status --check -
python3 - "$script_dir/assets/build-receipt-public.json" "$pin" "$bundle_sha" <<'PY'
import json, sys
receipt = json.load(open(sys.argv[1], encoding='utf-8'))
if (receipt.get('commit_sha') != sys.argv[2] or receipt.get('observed_commit_sha') != sys.argv[2]
    or receipt.get('status') != 'passed'
    or receipt.get('runtime_bundle_sha256') != sys.argv[3]):
    raise SystemExit('runtime metadata does not identify the fixed source commit')
PY

export DEBIAN_FRONTEND=noninteractive
apt-get -o Dir::Etc::sourceparts=- update
apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  ca-certificates python3.10 libgl1 libglib2.0-0 libxkbcommon-x11-0

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 /opt/swe-gui/apps /opt/swe-gui/bin /opt/swe-gui/manuals
if [[ -f "$app_root/install-receipt.json" && -x "$app_root/venv/bin/cq-editor" ]]; then
  python3 - "$app_root/install-receipt.json" "$pin" "$bundle_sha" <<'PY'
import json, sys
row = json.load(open(sys.argv[1], encoding='utf-8'))
if row.get('source_commit') != sys.argv[2] or row.get('runtime_bundle_sha256') != sys.argv[3] or row.get('build_result') != 'success':
    raise SystemExit('an installed CQ-editor has a different build identity')
PY
else
  [[ ! -e "$app_root" ]] || { echo 'existing CQ-editor installation is incomplete' >&2; exit 1; }
  [[ ! -e /opt/swe-gui/app && ! -L /opt/swe-gui/app ]] || { echo 'legacy application path is occupied' >&2; exit 1; }
  install -d -o root -g root -m 0755 "$app_root"
  tar -xzf "$bundle" -C "$app_root" --strip-components=3 --no-same-owner --same-permissions opt/swe-gui/app/
  [[ -x "$app_root/venv/bin/cq-editor" ]] || { echo 'archived CQ-editor entrypoint missing' >&2; exit 1; }
  ln -s "$app_root" /opt/swe-gui/app
fi

chmod -R a+rX "$app_root"
ln -sfn "$app_root/venv/bin/cq-editor" /opt/swe-gui/bin/cqeditor
install -d -o root -g root -m 0755 /opt/swe-gui/manuals/cqeditor
tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/cqeditor --no-same-owner --same-permissions
chmod -R a+rX /opt/swe-gui/manuals/cqeditor
"$app_root/venv/bin/python" - "$app_root" "$pin" "$bundle_sha" <<'PY'
import hashlib, importlib.metadata, json, pathlib, sys
from datetime import datetime, timezone
app_root, pin, bundle_sha = sys.argv[1:]
version = importlib.metadata.version('cq-editor')
if version != '0.8.dev0':
    raise SystemExit(f'unexpected CQ-editor version {version}')
module = pathlib.Path(app_root) / 'venv/lib/python3.10/site-packages/cq_editor/__init__.py'
module_sha = hashlib.sha256(module.read_bytes()).hexdigest()
if module_sha != '6728002245fa35b8da83573359d41afb23fe18cd66044ffdb2cdb55e1fff2457':
    raise SystemExit('installed module differs from fixed build')
receipt = {'app': 'cqeditor', 'build_result': 'success', 'source_commit': pin,
           'version': version, 'installed_at_utc': datetime.now(timezone.utc).isoformat(),
           'runtime_bundle_sha256': bundle_sha,
           'installed_module_sha256': module_sha, 'installed_module_path': str(module),
           'entrypoint': '/opt/swe-gui/bin/cqeditor'}
path = pathlib.Path(app_root) / 'install-receipt.json'
path.write_text(json.dumps(receipt, indent=2) + '\n', encoding='utf-8')
path.chmod(0o644)
PY
