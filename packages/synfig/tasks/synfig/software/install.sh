#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# Preserve the compiled prefix used by the fixed binary and its loadable modules.
app_root=/opt/swe-gui/app
bin_root=/opt/swe-gui/bin
source_commit=751779eedc3ec18c47e4d2d9f0265b86d3e45afd
runtime_sha256=933721bd8c440cb999d10cf54457c761bf3592b4fb318929314b00bf65cd56ba
gui_sha256=880635907a8f94d043c9ee531454b74514d393b5648690778e2156a73e6cda1d
cli_sha256=5cb49edb799a88613a89d9dd58840c1f8344f170e2db09c5ca01b18ded6fc668

repair_icon_theme() {
  python3 - "$app_root/share/synfig/icons/classic/index.theme" <<'PY'
import configparser
import sys
from pathlib import Path

path = Path(sys.argv[1])
if not path.is_file():
    raise SystemExit(f"missing Synfig classic icon theme: {path}")
theme = configparser.ConfigParser(interpolation=None)
theme.optionxform = str
theme.read(path)
if not theme.has_section("Icon Theme"):
    raise SystemExit(f"invalid Synfig classic icon theme: {path}")
theme.set("Icon Theme", "Inherits", "Humanity,Adwaita")
with path.open("w", encoding="utf-8") as output:
    theme.write(output)
PY
}

[[ "$(id -u)" == 0 ]] || { echo 'Synfig installation requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Synfig package requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Synfig package requires Ubuntu 22.04' >&2; exit 1; }

# Verify both the immutable payload and all extraction paths before installing.
python3 - "$script_dir/runtime-bundle.tar.gz" "$runtime_sha256" <<'CHECK_ARCHIVE'
import hashlib, sys, tarfile
from pathlib import Path, PurePosixPath
archive = Path(sys.argv[1])
if hashlib.sha256(archive.read_bytes()).hexdigest() != sys.argv[2]:
    raise SystemExit("Synfig runtime archive checksum mismatch")
with tarfile.open(archive, "r:gz") as bundle:
    for member in bundle:
        path = PurePosixPath(member.name)
        if member.isdir() and member.name.rstrip("/") in ("opt/swe-gui/apps", "opt/swe-gui/bin"):
            continue  # Empty historical scaffold directories; not extracted.
        if (path.is_absolute() or ".." in path.parts
                or path.parts[:3] != ("opt", "swe-gui", "app")
                or not (member.isfile() or member.isdir())):
            raise SystemExit(f"invalid Synfig runtime archive entry: {member.name}")
CHECK_ARCHIVE

export DEBIAN_FRONTEND=noninteractive
[[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
/opt/swe-gui/bin/apt-build update
/opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  ca-certificates humanity-icon-theme adwaita-icon-theme \
  libgtkmm-3.0-1v5 libxml++2.6-2v5 libmng2 libopenexr25 \
  libmagick++-6.q16-8 libavcodec58 libavformat58 libavutil56 \
  libswresample3 libswscale5 libmlt++7 libfftw3-double3 \
  libjack-jackd2-0 libltdl7 ffmpeg python3-pil

install -d -o root -g root -m 0755 "$app_root" "$bin_root"
tar -xzf "$script_dir/runtime-bundle.tar.gz" -C "$app_root" \
  --strip-components=3 --no-same-owner --no-same-permissions opt/swe-gui/app/
chown -R root:root "$app_root"
chmod -R a+rX "$app_root"
printf '%s  %s\n' "$gui_sha256" "$app_root/bin/synfigstudio" \
  "$cli_sha256" "$app_root/bin/synfig" | sha256sum --check --status
repair_icon_theme
install -m 0755 "$script_dir/launcher.sh" "$bin_root/synfig"

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/synfig
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES

install -d -o root -g root -m 0755 /opt/swe-gui/manuals/synfig
tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/synfig \
  --no-same-owner --no-same-permissions
chown -R root:root /opt/swe-gui/manuals/synfig
find /opt/swe-gui/manuals/synfig -type d -exec chmod 0755 {} +
find /opt/swe-gui/manuals/synfig -type f -exec chmod 0644 {} +
install -d -m 0755 /opt/swe-gui/materials/synfig
install -m 0644 "$script_dir/assets/garden.sif" /opt/swe-gui/materials/synfig/garden.sif

export LD_LIBRARY_PATH="$app_root/lib:${LD_LIBRARY_PATH:-}"
export XDG_DATA_DIRS="$app_root/share:/usr/local/share:/usr/share"
python3 - "$app_root" "$source_commit" "$runtime_sha256" <<'INSTALL_RECEIPT'
import datetime, hashlib, json, pathlib, subprocess, sys
root, commit, archive_sha256 = pathlib.Path(sys.argv[1]), sys.argv[2], sys.argv[3]
gui, cli = root / "bin/synfigstudio", root / "bin/synfig"
for binary in (gui, cli, *sorted((root / "lib").rglob("*.so"))):
    linked = subprocess.run(["ldd", str(binary)], text=True, capture_output=True, timeout=20)
    if linked.returncode != 0 or "not found" in linked.stdout + linked.stderr:
        raise SystemExit(f"Synfig runtime dependency check failed for {binary}: {linked.stdout}{linked.stderr}")
help_result = subprocess.run([str(cli), "--help"], text=True, capture_output=True, timeout=20)
if help_result.returncode != 0 or "Usage:" not in help_result.stdout:
    raise SystemExit("installed Synfig CLI help check failed")
receipt = {
    "app": "synfig", "install_mode": "runtime-bundle", "install_result": "success",
    "build_result": "success", "source_commit": commit,
    "runtime_archive_sha256": archive_sha256,
    "version": "1.5.5", "version_source": "fixed prebuilt runtime provenance",
    "cli_help_exit_code": help_result.returncode,
    "gui_binary": str(gui), "gui_binary_sha256": hashlib.sha256(gui.read_bytes()).hexdigest(),
    "cli_binary_sha256": hashlib.sha256(cli.read_bytes()).hexdigest(),
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "os": "Ubuntu 22.04", "build_system": "prebuilt CMake/Ninja Release",
    "runtime_dependency_check": "passed",
}
(root / "install-receipt.json").write_text(json.dumps(receipt, indent=2) + "\n")
INSTALL_RECEIPT
chmod 0644 "$app_root/install-receipt.json"
install -d -o root -g root -m 0755 /opt/swe-gui/apps
ln -s "$app_root" /opt/swe-gui/apps/synfig
