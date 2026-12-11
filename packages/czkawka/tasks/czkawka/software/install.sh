#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/czkawka
app_root=/opt/swe-gui/apps/czkawka
bin_root=/opt/swe-gui/bin
pin=baead759c7d0e31832062418b56de9ae9770000d
binary_sha=10bf8b238405e478695685c9a0881a190003ec4538387b0ffd37a9d641d5c663

[[ "$(id -u)" == 0 ]] || { echo 'Czkawka install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Czkawka requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Czkawka requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$binary_sha" "$script_dir/assets/czkawka_gui" | sha256sum -c -

export DEBIAN_FRONTEND=noninteractive
apt-get -o Dir::Etc::sourceparts=- update
apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  libgtk-4-1 libgdk-pixbuf-2.0-0 libglib2.0-0 libpango-1.0-0 \
  libcairo2 libavcodec58 libavformat58 libavutil56 libswscale5 \
  ffmpeg xdotool scrot at-spi2-core ca-certificates

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root" /opt/swe-gui/manuals/czkawka
install -m 0755 "$script_dir/assets/czkawka_gui" "$app_root/czkawka_gui"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/czkawka"
tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/czkawka
ldd "$app_root/czkawka_gui" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  echo 'Czkawka runtime has unresolved libraries' >&2
  exit 1
fi
printf '%s  %s\n' "$binary_sha" "$app_root/czkawka_gui" | sha256sum -c -
python3 - "$app_root/install-receipt.json" "$pin" "$binary_sha" <<'PY'
import datetime
import json
from pathlib import Path
import sys

path, pin, binary_sha = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
receipt = {
    "app": "czkawka", "build_result": "success", "source_commit": pin,
    "version": "GTK GUI 11.0.0", "binary_sha256": binary_sha,
    "build_identity": "bundled build",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
path.chmod(0o644)
PY

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/czkawka
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
