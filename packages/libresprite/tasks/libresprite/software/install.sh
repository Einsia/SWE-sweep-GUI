#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/libresprite
build_root=/var/lib/swe-gui/build/libresprite
archive="$script_dir/assets/fixed-runtime.tar.gz"
archive_sha=6d183bf0cebffc18af7b0550645eec6689903154c3650154a66e2dd695438340
binary_sha=50ac522d2a90eda0b6fe0de45ade17de06fd8c740e3d97a0156a86bca4949a59
pin=a53586cc6f48e5491a13589243a76976086b15e4

[[ "$(id -u)" == 0 ]] || { echo 'Install as root' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 && "$(uname -m)" == x86_64 ]] || {
  echo 'Requires the selected Ubuntu 22.04 x86_64 desktop' >&2; exit 1;
}
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" /opt/swe-gui/bin

# The archive contains the fixed source build. Verify both archive identity
# and executable bytes.
work="$(mktemp -d "$build_root/unpack.XXXXXXXX")"
tar -xzf "$archive" -C "$work" --no-same-owner --no-same-permissions
payload="$work/opt/swe-gui/app"
test -x "$payload/bin/libresprite"
printf '%s  %s\n' "$binary_sha" "$payload/bin/libresprite" | sha256sum --status --check -

test -x /opt/swe-gui/bin/apt-build
/opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  libsdl2-2.0-0 libsdl2-image-2.0-0 libfreetype6 libpng16-16 libjpeg-turbo8 \
  libgif7 libcurl4 libarchive13 libtinyxml2-9 libpixman-1-0 libwebp7 \
  libxcursor1 libx11-6 libxi6 libxcb1 zlib1g libstdc++6

install -d -m 0755 "$app_root/runtime"
cp -a "$payload/." "$app_root/runtime/"
chmod -R a+rX "$app_root/runtime"
if [[ -e /opt/swe-gui/app && ! -L /opt/swe-gui/app ]]; then
  echo 'Unexpected existing /opt/swe-gui/app path' >&2
  exit 1
fi
if [[ -L /opt/swe-gui/app && "$(readlink /opt/swe-gui/app)" != "$app_root/runtime" ]]; then
  echo 'Unexpected existing /opt/swe-gui/app symlink' >&2
  exit 1
fi
ln -sfn "$app_root/runtime" /opt/swe-gui/app
install -m 0755 "$script_dir/launcher.sh" /opt/swe-gui/bin/libresprite

ldd "$app_root/runtime/bin/libresprite" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  echo 'Runtime library missing; see private ldd record' >&2
  exit 1
fi
printf '%s  %s\n' "$binary_sha" "$app_root/runtime/bin/libresprite" | sha256sum --status --check -

python3 - "$app_root/install-receipt.json" "$archive_sha" "$binary_sha" "$pin" <<'PY'
import datetime
import json
from pathlib import Path
import sys

path = Path(sys.argv[1])
receipt = {
    "app": "libresprite",
    "build_result": "success",
    "source_commit": sys.argv[4],
    "version": "LibreSprite 1.2-dev (local build)",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "build_kind": "fixed-pin binary archive",
    "runtime_archive_sha256": sys.argv[2],
    "binary_sha256": sys.argv[3],
    "entrypoint": "/opt/swe-gui/bin/libresprite",
    "runtime_path": "/opt/swe-gui/apps/libresprite/runtime/bin/libresprite",
}
path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
path.chmod(0o644)
PY
rm -rf -- "$work"

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/libresprite
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
