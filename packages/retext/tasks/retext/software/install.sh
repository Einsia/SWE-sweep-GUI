#!/usr/bin/env bash
set -Eeuo pipefail
umask 022
app=retext
pin=171426dcbcbdbaca7b9ef406b77ebcd2fbd9e2e1
runtime_sha=d25318e0995bdff9461775671c86ae05c53602b576118286a0eed04e3e5ba641
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
runtime_root=/opt/swe-gui/app
app_root="/opt/swe-gui/apps/$app"
bin_root=/opt/swe-gui/bin
build_root="/var/lib/swe-gui/build/$app"

[[ "$(id -u)" == 0 ]] || { echo 'Installation requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$runtime_sha" "$script_dir/assets/runtime-bundle.tar.gz" | sha256sum --status --check -
printf '%s  %s\n' 'edf5ebc216dc8d059e9b0e3bef51ed485e912847e0b460e808acc78200bbcaa0' "$script_dir/provenance/runtime.json" | sha256sum --status --check -
printf '%s  %s\n' '73806624d3515284d7475e0b8c4a5b6fc0479be8fdc0c0f04717769cbedee76e' "$script_dir/verify-runtime.py" | sha256sum --status --check -
[[ ! -L "$runtime_root" ]] || { echo 'Runtime root must not be a symlink' >&2; exit 1; }
if [[ -e "$runtime_root" ]]; then
  [[ -d "$runtime_root" && -f "$runtime_root/.swe-sweep-gui-app" && "$(cat "$runtime_root/.swe-sweep-gui-app")" == "$app" ]] || {
    echo 'Existing runtime root belongs to another or untracked installation' >&2; exit 1;
  }
fi
if [[ -e "$app_root" || -L "$app_root" ]]; then
  [[ -L "$app_root" && "$(readlink "$app_root")" == ../app ]] || {
    echo 'Existing app path is not this package compatibility link' >&2; exit 1;
  }
fi
install -d -o root -g root -m 0700 "$build_root"
export DEBIAN_FRONTEND=noninteractive
apt_ubuntu() {
  apt-get -o Dir::Etc::sourcelist=/etc/apt/sources.list -o Dir::Etc::sourceparts=- "$@"
}
apt_ubuntu update -qq
apt_ubuntu install -y --no-install-recommends python3 libgl1 libxcb-cursor0 libxkbcommon-x11-0
install -d -o root -g root -m 0755 "$runtime_root" /opt/swe-gui/apps "$bin_root"
printf '%s\n' "$app" > "$runtime_root/.swe-sweep-gui-app"
# Keep the archived absolute interpreter paths and entrypoint bytes intact.
tar --extract --gzip --file "$script_dir/assets/runtime-bundle.tar.gz" --directory / \
  --no-same-owner --no-same-permissions opt/swe-gui/app
if [[ ! -L "$app_root" ]]; then ln -s ../app "$app_root"; fi
chmod -R a+rX "$runtime_root"
"$runtime_root/venv/bin/python" "$script_dir/verify-runtime.py" "$runtime_root" \
  "$script_dir/provenance/runtime.json" > "$build_root/runtime-identity.json"
"$runtime_root/venv/bin/python" -c 'import ReText; import markups; import PyQt6.QtCore'
runuser -u qa -- "$runtime_root/venv/bin/python" -c 'import ReText; import markups; import PyQt6.QtCore' 
install -o root -g root -m 0755 "$script_dir/launcher.sh" "$bin_root/$app"
"$runtime_root/venv/bin/python" - "$runtime_root/install-receipt.json" \
  "$script_dir/provenance/runtime.json" "$build_root/runtime-identity.json" <<'RECEIPT'
import datetime
import hashlib
import json
from pathlib import Path
import sys
receipt_path, provenance_path, identity_path = map(Path, sys.argv[1:])
p = json.loads(provenance_path.read_text())
record = {
    "app": p["app"], "status": "installed", "build_result": "success",
    "install_mode": "runtime-bundle", "source_commit": p["source_commit"],
    "runtime_archive_sha256": p["runtime_archive_sha256"], "version": p["version"],
    "entrypoint": "/opt/swe-gui/bin/" + p["app"],
    "runtime_identity": json.loads(identity_path.read_text()),
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "gui_smoke": "not_run_by_installer",
}
receipt_path.write_text(json.dumps(record, indent=2) + "\n")
receipt_path.chmod(0o644)
RECEIPT
