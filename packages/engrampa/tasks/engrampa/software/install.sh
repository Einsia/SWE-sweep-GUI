#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/engrampa
bin_root=/opt/swe-gui/bin
build_root=/var/lib/swe-gui/build/engrampa
runtime_archive="$script_dir/assets/runtime-bundle.tar.gz"
runtime_sha=d8747a7c5b6643b48eb7160ba4a2231bad499501ecbc2f444c87d41f3c2564b3
binary_sha=04339928256ef40a24dc54941f518f78ca1e53e727892863918b13c0c1cd5c79
source_commit=bd3658c2d4a24f2841ba1cdb1fa9aeff490df74f

fail() { printf 'Engrampa install: %s\n' "$*" >&2; exit 1; }
[[ "$(id -u)" == 0 ]] || fail 'root required'
[[ "$(uname -m)" == x86_64 ]] || fail 'Ubuntu x86_64 required'
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || fail 'Ubuntu 22.04 required'
printf '%s  %s\n' "$runtime_sha" "$runtime_archive" | sha256sum --status --check - \
  || fail 'frozen runtime archive hash mismatch'

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root" /opt/swe-gui/manuals/engrampa
# The frozen Meson build embeds /opt/swe-gui/app as its data/libexec prefix.
# Keep its files under the package-owned app root and expose that exact prefix.
if [[ -L /opt/swe-gui/app ]]; then
  [[ "$(readlink -f /opt/swe-gui/app)" == "$app_root" ]] || fail 'compiled prefix points elsewhere'
elif [[ -e /opt/swe-gui/app ]]; then
  fail 'compiled prefix is occupied by an unrelated installation'
else
  ln -s "$app_root" /opt/swe-gui/app
fi
apt_build=/opt/swe-gui/bin/apt-build
[[ -x "$apt_build" ]] || fail 'staged Ubuntu package source helper missing'
"$apt_build" update
"$apt_build" install -y --no-install-recommends \
  libgtk-3-0 libarchive13 libmagic1 libjson-glib-1.0-0 libsm6 libice6 \
  p7zip-full unzip zip unrar-free unar tar xz-utils zstd gzip bzip2 \
  binutils file \
  caja=1.26.0-1ubuntu1 \
  libglib2.0-bin

stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
tar -xzf "$runtime_archive" -C "$stage" \
  || fail 'frozen runtime could not be unpacked'
[[ -x "$stage/opt/swe-gui/app/bin/engrampa" ]] || fail 'archive lacks Engrampa executable'
printf '%s  %s\n' "$binary_sha" "$stage/opt/swe-gui/app/bin/engrampa" \
  | sha256sum --status --check - || fail 'installed executable identity mismatch'
cp -a "$stage/opt/swe-gui/app/." "$app_root/"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/engrampa"
tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/engrampa \
  || fail 'manual archive could not be unpacked'
[[ -s /opt/swe-gui/manuals/engrampa/help/C/index.docbook ]] || fail 'offline manual missing'
ldd "$app_root/bin/engrampa" > "$build_root/ldd.txt"
! grep -q 'not found' "$build_root/ldd.txt" || fail 'unresolved Engrampa library'
printf '%s  %s\n' "$binary_sha" "$app_root/bin/engrampa" \
  | sha256sum --status --check - || fail 'installed executable changed'
observed_version="$("$app_root/bin/engrampa" --version)" || fail 'installed executable version query failed'
[[ "$observed_version" == *1.28.2* ]] || fail "unexpected installed version: $observed_version"

python3 - "$app_root/install-receipt.json" "$source_commit" "$runtime_sha" "$binary_sha" "$observed_version" <<'PY'
from datetime import datetime, timezone
import json
from pathlib import Path
import subprocess
import sys

path = Path(sys.argv[1])
backend_packages = (
    "p7zip-full", "unzip", "zip", "unrar-free", "unar", "tar",
    "xz-utils", "zstd", "gzip", "bzip2", "binutils", "file", "caja",
)
backend_versions = {
    package: subprocess.check_output(
        ["dpkg-query", "-W", "-f=${Version}", package], text=True
    ).strip()
    for package in backend_packages
}
receipt = {
    "app": "engrampa",
    "build_result": "success",
    "source_commit": sys.argv[2],
    "runtime_archive_sha256": sys.argv[3],
    "binary_sha256": sys.argv[4],
    "version": sys.argv[5],
    "backend_versions": backend_versions,
    "entrypoint": "/opt/swe-gui/bin/engrampa",
    "installed_at_utc": datetime.now(timezone.utc).isoformat(),
    "installation_method": "fixed-pin public runtime",
}
path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
PY
chmod 0644 "$app_root/install-receipt.json"

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/engrampa
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
