#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/napari
app_root=/opt/swe-gui/apps/napari
bin_root=/opt/swe-gui/bin
pin=26e0edadd41d2b4ae6eaebcb041a58ab964ae39c
archive="$script_dir/assets/runtime-bundle.tar.gz"
runtime_root=/opt/swe-gui/app
runtime_sha=e6e49fb8267cccb26d55bf7e9987046723d031020b83547cced8c88fb1857614
archive_sha=d5bb8c406abb34aaffa8196e8d1f87d819d5302ab2228f6e595329f1a30022bd

[[ "$(id -u)" == 0 ]] || { echo 'napari install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'napari package requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'napari package requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$runtime_sha" "$archive" | sha256sum --status --check -
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 /opt/swe-gui/apps "$bin_root"

apt-get -o Dir::Etc::sourceparts=- update -qq
DEBIAN_FRONTEND=noninteractive apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  ca-certificates python3-pip libegl1 libopengl0 libgl1 libxkbcommon-x11-0 \
  libxcb-xinerama0 libxcb-cursor0

# Keep the exact QA runtime prefix: its interpreter links and shebangs are absolute.
[[ ! -e "$runtime_root" && ! -L "$runtime_root" ]] || { echo 'Runtime destination already exists; use a fresh guest' >&2; exit 1; }
[[ ! -e "$app_root" && ! -L "$app_root" ]] || { echo 'Application destination already exists' >&2; exit 1; }
tar -xzf "$archive" -C / --no-same-owner --no-same-permissions opt/swe-gui/app
ln -s "$runtime_root" "$app_root"
# Both the fixed managed Python and its venv are public runtime files.
chown -R root:root "$runtime_root"
chmod -R u=rwX,go=rX "$runtime_root"
[[ "$(stat -c %a "$build_root")" == 700 ]] || { echo 'private build root mode changed' >&2; exit 1; }
[[ "$(id -u qa)" == 1001 ]] || { echo 'expected qa account is missing' >&2; exit 1; }
public_python="$app_root/venv/bin/python"
resolved_python="$(readlink -e -- "$public_python")"
case "$resolved_python" in
  "$runtime_root/python/"*) ;;
  *) echo "venv Python resolves outside the public managed runtime: $resolved_python" >&2; exit 1 ;;
esac
while IFS= read -r -d '' link; do
  target="$(readlink -e -- "$link")" || { echo "broken installed symlink: $link" >&2; exit 1; }
  case "$target" in
    "$build_root"|"$build_root/"*) echo "installed symlink reaches private build tree: $link" >&2; exit 1 ;;
  esac
done < <(find "$runtime_root" -type l -print0)
cd /
runuser -u qa -- "$resolved_python" -c 'import _ctypes, _ssl, sqlite3, sys; assert sys.version_info[:3] == (3, 12, 11)'
version=0.7.1.dev1+g26e0edadd
runuser -u qa -- "$public_python" - "$public_python" "$resolved_python" "$runtime_root" "$version" <<'PY'
import napari
import platform
from pathlib import Path
import sys

public, resolved, app_root, version = sys.argv[1:]
release = platform.freedesktop_os_release()
package = Path(napari.__file__).resolve()
assert Path(sys.executable).samefile(public)
assert Path(public).resolve(strict=True) == Path(resolved)
assert Path(resolved).is_relative_to(Path(app_root) / 'python')
assert package.is_relative_to(Path(app_root) / 'venv')
assert sys.version_info[:3] == (3, 12, 11)
assert platform.machine() == 'x86_64'
assert release['ID'] == 'ubuntu' and release['VERSION_ID'] == '22.04'
assert napari.__version__ == version
PY
install -m 0755 "$script_dir/launcher.sh" "$bin_root/napari"
install -d -o root -g root -m 0755 /opt/swe-gui/manuals/napari
tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/napari --no-same-owner --no-same-permissions
find /opt/swe-gui/manuals/napari -type f -exec chmod 0644 {} +
runuser -u qa -- test -r /opt/swe-gui/manuals/napari/README.md
runuser -u qa -- test -r /opt/swe-gui/manuals/napari/provenance.json
# BEGIN OPTIONAL DEPENDENCIES
optional_dependency_dir="$script_dir/dependencies"
bash "$optional_dependency_dir/setup-optional-zarr.sh"
# END OPTIONAL DEPENDENCIES

python3 - "$app_root/install-receipt.json" "$pin" "$version" "$archive_sha" "$public_python" "$resolved_python" <<'PY'
import datetime
import json
from pathlib import Path
import sys

path, commit, version, digest, public_python, resolved_python = sys.argv[1:]
receipt = {"app": "napari", "build_result": "success", "status": "installed",
           "source_commit": commit, "software_commit": commit, "version": version,
           "source_archive_sha256": digest, "python_version": "3.12.11",
           "python_entrypoint": public_python, "python_resolved": resolved_python,
           "managed_python_root": "/opt/swe-gui/app/python",
           "install_mode": "runtime-bundle", "runtime_archive_sha256": "e6e49fb8267cccb26d55bf7e9987046723d031020b83547cced8c88fb1857614",
           "architecture": "x86_64", "os_id": "ubuntu", "os_version_id": "22.04",
           "qa_interpreter_and_import_probe": "pass",
           "entrypoint": "/opt/swe-gui/bin/napari",
           "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat()}
Path(path).write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
PY
chmod 0644 "$app_root/install-receipt.json"

