#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

slug=beekeeperstudio
pin=345593fb71e419fc9aac9aaa7068f126813a384e
archive_sha=e3b3fc554c498ec844f3d370a210345413422857ec26b65ec7c6e41dec296524
binary_sha=3ba9114b7fbaafaf548f72c5d1bc86b7dc81098a85361784359c2c1199625bfc
asar_sha=98bdf27730be7198ff27c1a2ed55b6141c0d7a76e0e125cc4a9f28112fcc4447
software_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$software_dir/assets/public-runtime-bundle.tar.gz"
app_root="/opt/swe-gui/apps/$slug"
runtime="$app_root/runtime"
build_root="/var/lib/swe-gui/build/$slug"

[[ $(id -u) == 0 ]] || { echo 'root required' >&2; exit 1; }
[[ $(uname -m) == x86_64 ]] || { echo 'x86_64 required' >&2; exit 1; }
. /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 22.04 ]] || { echo 'Ubuntu 22.04 required' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --check --status

apt-get -o Dir::Etc::sourcelist=/opt/swe-gui/apt/ubuntu-build.list \
  -o Dir::Etc::sourceparts=- update -qq
DEBIAN_FRONTEND=noninteractive apt-get \
  -o Dir::Etc::sourcelist=/opt/swe-gui/apt/ubuntu-build.list \
  -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  libgtk-3-0 libnss3 libnspr4 libasound2 libxss1 libxtst6 libgbm1 \
  libatk-bridge2.0-0 libatspi2.0-0 libx11-xcb1 libnotify4 libsecret-1-0

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$runtime" /opt/swe-gui/bin
tar -xzf "$archive" -C "$runtime" --strip-components=3 opt/swe-gui/app/
test -x "$runtime/beekeeper-studio"
test -x "$runtime/beekeeper-studio-bin"
test -f "$runtime/resources/app.asar"
printf '%s  %s\n' "$binary_sha" "$runtime/beekeeper-studio-bin" | sha256sum --check --status
printf '%s  %s\n' "$asar_sha" "$runtime/resources/app.asar" | sha256sum --check --status
chmod -R a+rX "$runtime"
install -m 0755 "$software_dir/launcher.sh" /opt/swe-gui/bin/$slug
install -d -o qa -g qa -m 0755 /home/qa/work
tar -xzf "$software_dir/assets/sample-data.tar.gz" -C /home/qa/work --no-same-owner --no-same-permissions
chown qa:qa /home/qa/work/sample.sqlite
chmod 0644 /home/qa/work/sample.sqlite

python3 - "$app_root/install-receipt.json" "$pin" "$archive_sha" "$binary_sha" "$asar_sha" <<'PY'
import datetime
import json
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
receipt = {
    "app": "beekeeperstudio",
    "build_result": "success",
    "source_commit": sys.argv[2],
    "version": "6.2.1 Community/Free",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "runtime_archive_sha256": sys.argv[3],
    "binary_sha256": sys.argv[4],
    "app_asar_sha256": sys.argv[5],
}
path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
path.chmod(0o644)
PY
