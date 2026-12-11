#!/usr/bin/env bash
set -Eeuo pipefail

slug=simplescreenrecorder
pin=8bab65713a8cd668a76047fa32059d8df8c7d648
archive_sha=921175741988bfeb6193584b793dd1257adfb11e65516e012585819694cc083f
binary_sha=d13748eb5cffc83e19ffd91f935246a115327be7ea9449e174e3d8c2ec02afce
software_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
archive="$software_dir/assets/public-runtime-bundle.tar.gz"
install_root="/opt/swe-gui/apps/$slug"
build_root="/var/lib/swe-gui/build/$slug"

[[ $(id -u) -eq 0 ]] || { echo 'install.sh requires root' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum -c -
[[ $(tar -tzf "$archive" | grep -c '^opt/swe-gui/app/bin/simplescreenrecorder$') -eq 1 ]]
[[ ! -e "$install_root" && ! -L "$install_root" ]] || { echo "existing install: $install_root" >&2; exit 1; }
[[ ! -e /opt/swe-gui/app && ! -L /opt/swe-gui/app ]] || { echo 'existing /opt/swe-gui/app' >&2; exit 1; }

export DEBIAN_FRONTEND=noninteractive
[[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
/opt/swe-gui/bin/apt-build update
/opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  libqt5widgets5 libqt5x11extras5 libavformat58 libavcodec58 libavutil56 libswscale5 \
  libpulse0 libasound2 libjack-jackd2-0 libx11-6 libxext6 libxi6 libxfixes3 \
  libxrandr2 libxinerama1 libv4l-0 libgl1 libglu1-mesa ffmpeg pulseaudio-utils python3

install -d -m 0700 "$build_root"
stage=$(mktemp -d "$build_root/stage.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT
tar -xzf "$archive" -C "$stage" --no-same-owner
test -x "$stage/opt/swe-gui/app/bin/simplescreenrecorder"
printf '%s  %s\n' "$binary_sha" "$stage/opt/swe-gui/app/bin/simplescreenrecorder" | sha256sum -c -
install -d -m 0755 /opt/swe-gui/apps /opt/swe-gui/bin /opt/swe-gui/manuals
mv "$stage/opt/swe-gui/app" "$install_root"
ln -s "$install_root" /opt/swe-gui/app
ln -s "$install_root/bin/simplescreenrecorder" "/opt/swe-gui/bin/$slug"
test -f "$install_root/lib/libssr-glinject.so"
printf '%s\n' "$install_root/lib" > /etc/ld.so.conf.d/swe-sweep-gui-simplescreenrecorder.conf
ldconfig
install -d -m 0755 "/opt/swe-gui/manuals/$slug"
tar -xzf "$software_dir/manuals.tar.gz" -C "/opt/swe-gui/manuals/$slug" --no-same-owner
installed_sha=$(sha256sum "$install_root/bin/simplescreenrecorder" | cut -d' ' -f1)
[[ "$installed_sha" == "$binary_sha" ]]
version_output=$(QT_QPA_PLATFORM=offscreen "$install_root/bin/simplescreenrecorder" --version 2>&1)
version=$(awk '/^SimpleScreenRecorder / { print; exit }' <<< "$version_output")
[[ -n "$version" ]] || { echo 'could not read installed version' >&2; exit 1; }
python3 - "$install_root/install-receipt.json" "$pin" "$version" "$binary_sha" "$archive_sha" <<'PY'
import json
import sys
from datetime import datetime, timezone

path, pin, version, binary_sha, archive_sha = sys.argv[1:]
receipt = {
    "app": "simplescreenrecorder", "build_result": "success",
    "source_commit": pin, "version": version,
    "build_identity": "historical fixed-pin public runtime; installed prebuilt binary",
    "executable_sha256": binary_sha, "runtime_archive_sha256": archive_sha,
    "installed_at": datetime.now(timezone.utc).isoformat(),
}
with open(path, "w", encoding="utf-8") as stream:
    json.dump(receipt, stream, indent=2)
    stream.write("\n")
PY

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/simplescreenrecorder
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
