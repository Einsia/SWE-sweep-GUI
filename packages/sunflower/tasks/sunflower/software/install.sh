#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/sunflower
build_root=/var/lib/swe-gui/build/sunflower
bin_root=/opt/swe-gui/bin
runtime_archive="$script_dir/assets/public-runtime-bundle.tar.gz"
materials_archive="$script_dir/assets/public-materials.tar.gz"
pin=6cd3fa6fb7c1eb28bb81665a01115c44da377b6c

[[ "$(id -u)" -eq 0 ]] || { echo 'Sunflower install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Sunflower package requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Sunflower package requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' a0b7d1c58d68dfd51afdfa0db470e57fcba5d385a073ca9cb391620f9eb20446 "$runtime_archive" | sha256sum --status --check -
printf '%s  %s\n' 0aefae9c759873e4b418105f81c40ed602efbc6ccbde3e3ebcba4dbf1a362e8d "$materials_archive" | sha256sum --status --check -

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root" /opt/swe-gui/manuals
export DEBIAN_FRONTEND=noninteractive
apt-get -o Dir::Etc::sourceparts=- update
apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  python3 python3-gi python3-cairo python3-chardet python3-pil \
  gir1.2-gtk-3.0 gir1.2-notify-0.7 gir1.2-vte-2.91 \
  gir1.2-gtksource-4 gir1.2-gnomedesktop-3.0 desktop-file-utils \
  xdotool scrot xclip

tar -xzf "$runtime_archive" -C "$app_root" --strip-components=3 opt/swe-gui/app
tar -xzf "$materials_archive" -C / opt/swe-gui/manuals
install -m 0755 "$script_dir/launcher.sh" "$bin_root/sunflower"
test -f "$app_root/local/lib/python3.10/dist-packages/sunflower/__main__.py"
test -x "$app_root/local/bin/sunflower"
test -s /opt/swe-gui/manuals/upstream/Commands-menu.md

python3 - "$app_root/install-receipt.json" "$pin" "$runtime_archive" "$materials_archive" <<'PY'
import datetime
import hashlib
import json
from pathlib import Path
import sys

dest, pin, runtime, materials = sys.argv[1:]
digest = lambda p: hashlib.sha256(Path(p).read_bytes()).hexdigest()
receipt = {
    "app": "sunflower", "build_result": "success", "source_commit": pin,
    "version": "0.6.64", "build_identity": "historical fixed-pin public runtime bundle",
    "runtime_archive_sha256": digest(runtime), "materials_archive_sha256": digest(materials),
    "entrypoint": "/opt/swe-gui/bin/sunflower",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
Path(dest).write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
PY
chmod 0644 "$app_root/install-receipt.json"
