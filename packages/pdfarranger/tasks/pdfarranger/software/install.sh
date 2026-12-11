#!/usr/bin/env bash
set -Eeuo pipefail
umask 022
app=pdfarranger
pin=594f7d91a7e63483b312f831514ec8c89bf36522
runtime_sha=e670279d9d6bf4ce5d356858098695088651af4b2cc2a110870bb2ea1e961106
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
printf '%s  %s\n' '9c6adb98b1c06614b2bd82ff31a1c2565c0f8728eddb32e0ed30109c73f32a5d' "$script_dir/provenance/runtime.json" | sha256sum --status --check -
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
[[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
/opt/swe-gui/bin/apt-build update
/opt/swe-gui/bin/apt-build install -y --no-install-recommends python3 python3-gi python3-gi-cairo gir1.2-gtk-3.0 gir1.2-poppler-0.18 gir1.2-handy-1 python3-dateutil python3-pil poppler-utils groff-base printer-driver-cups-pdf
install -d -o root -g root -m 0755 "$runtime_root" /opt/swe-gui/apps "$bin_root"
printf '%s\n' "$app" > "$runtime_root/.swe-sweep-gui-app"
# Keep the archived absolute interpreter paths and entrypoint bytes intact.
tar --extract --gzip --file "$script_dir/assets/runtime-bundle.tar.gz" --directory / \
  --no-same-owner --no-same-permissions opt/swe-gui/app
if [[ ! -L "$app_root" ]]; then ln -s ../app "$app_root"; fi
chmod -R a+rX "$runtime_root"
"$runtime_root/venv/bin/python" "$script_dir/verify-runtime.py" "$runtime_root" \
  "$script_dir/provenance/runtime.json" > "$build_root/runtime-identity.json"
# Keep the QA-specific optional dependency separate from the immutable runtime.
"$runtime_root/venv/bin/pip" install --disable-pip-version-check --no-cache-dir \
  --no-deps --upgrade --target "$runtime_root/optional" 'img2pdf==0.6.3'
PYTHONPATH="$runtime_root/optional" "$runtime_root/venv/bin/python" -c \
  'import importlib.metadata as m; assert m.version("img2pdf") == "0.6.3"'
install -m 0644 "$script_dir/assets/project.pdf" "$runtime_root/project.pdf"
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
record.update({"installed_module_sha256": p["runtime_identity_files"]["venv/lib/python3.10/site-packages/pdfarranger/pdfarranger.py"], "optional_img2pdf": "0.6.3", "print_driver": "printer-driver-cups-pdf"})
receipt_path.write_text(json.dumps(record, indent=2) + "\n")
receipt_path.chmod(0o644)
RECEIPT
