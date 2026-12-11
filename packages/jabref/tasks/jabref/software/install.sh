#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

app_root=/opt/swe-gui/apps/jabref
build_root=/var/lib/swe-gui/build/jabref
bin_root=/opt/swe-gui/bin
materials_root=/opt/swe-gui/materials/jabref
source_commit=177f0db5cba9bb280b156124b8723c769e09f690
archive_sha=f226323f3400a2c4cabfc1d4ce41fc09c7ce3f5fb3c69f5857a4735661ebc1d2
jar_sha=7a7d5b90b3c3a789571df3b18ee60d69d60b9cae7f1cb45cd6bde274f5392a40
jabkit_archive_sha=02679e1330ab5472c79a7650bf8905aec6240cbf66c3703051cc08a7f7960c08
jabkit_jar_sha=e3038b26ac26810d6c896c1d88825cc010ceb6ce7a24992ed5d71817e0e47585
jablib_jar_sha=6682b88a10ae171ec6739b950de979ffafc4c20b2a0662681baff192c6e8cfa2
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
jabkit_archive="$script_dir/assets/jabkit-177f0db5.tar.gz"

[[ "$(id -u)" == 0 ]] || { echo 'JabRef install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'JabRef package requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'JabRef package requires Ubuntu 22.04' >&2; exit 1; }

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root" "$materials_root"
if [[ -x "$app_root/runtime/bin/jabgui" && -x "$app_root/runtime/jdk/bin/java" ]]; then
  printf '%s  %s\n' "$jar_sha" "$app_root/runtime/lib/jabgui-100.0.0.jar" | sha256sum --status --check -
else
  printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
  apt-get -o Dir::Etc::sourcelist=/etc/apt/sources.list -o Dir::Etc::sourceparts=- update -qq
  DEBIAN_FRONTEND=noninteractive apt-get -o Dir::Etc::sourcelist=/etc/apt/sources.list \
    -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
    ca-certificates libgtk-3-0 libgl1 libxtst6 libxrender1 libxi6 libasound2 \
    libnss3 libxss1 libxrandr2 libfontconfig1 libfreetype6 libcups2
  work="$(mktemp -d "$build_root/unpack.XXXXXXXX")"
  tar -xzf "$archive" -C "$work" --no-same-owner --no-same-permissions
  [[ -x "$work/opt/swe-gui/app/bin/jabgui" && -x "$work/opt/swe-gui/app/jdk/bin/java" ]]
  printf '%s  %s\n' "$jar_sha" "$work/opt/swe-gui/app/lib/jabgui-100.0.0.jar" | sha256sum --status --check -
  mv "$work/opt/swe-gui/app" "$app_root/runtime"
  rm -rf -- "$work"
fi

printf '%s  %s\n' "$jabkit_archive_sha" "$jabkit_archive" | sha256sum --status --check -
if [[ -e "$app_root/runtime/jabkit" ]]; then
  [[ -x "$app_root/runtime/jabkit/bin/jabkit" ]]
else
  work="$(mktemp -d "$build_root/jabkit.XXXXXXXX")"
  tar -xzf "$jabkit_archive" -C "$work" --no-same-owner --no-same-permissions
  [[ -x "$work/bin/jabkit" ]]
  mv "$work" "$app_root/runtime/jabkit"
fi
printf '%s  %s\n' "$jabkit_jar_sha" "$app_root/runtime/jabkit/lib/jabkit-100.0.0.jar" | sha256sum --status --check -
printf '%s  %s\n' "$jablib_jar_sha" "$app_root/runtime/jabkit/lib/jablib.jar" | sha256sum --status --check -
[[ "$(find "$app_root/runtime/jabkit/lib" -maxdepth 1 -type f | wc -l)" -eq 126 ]]

install -o root -g root -m 0755 "$script_dir/launcher.sh" "$bin_root/jabref"
install -o root -g root -m 0755 "$script_dir/jabkit-launcher.sh" "$bin_root/jabkit"
install -o root -g root -m 0644 "$script_dir/assets/garden.bib" "$materials_root/garden.bib"
chmod -R a+rX "$app_root/runtime"
python3 - "$app_root/install-receipt.json" "$source_commit" "$archive_sha" "$jar_sha" "$jabkit_archive_sha" "$jabkit_jar_sha" "$jablib_jar_sha" <<'PY'
import datetime
import json
import os
from pathlib import Path
import sys
import tempfile

dest = Path(sys.argv[1])
receipt = {
    'app': 'jabref', 'build_result': 'success', 'build_mode': 'verified_prebuilt_fixed_pin',
    'source_commit': sys.argv[2], 'software_commit': sys.argv[2], 'version': '100.0.0',
    'runtime_archive_sha256': sys.argv[3], 'jabgui_jar_sha256': sys.argv[4],
    'jabkit_archive_sha256': sys.argv[5], 'jabkit_jar_sha256': sys.argv[6],
    'jabkit_jablib_sha256': sys.argv[7], 'jabkit_entrypoint': '/opt/swe-gui/bin/jabkit',
    'java_home': '/opt/swe-gui/apps/jabref/runtime/jdk',
    'entrypoint': '/opt/swe-gui/bin/jabref',
    'installed_at_utc': datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
fd, temp = tempfile.mkstemp(prefix='.install-receipt.', dir=dest.parent)
try:
    with os.fdopen(fd, 'w', encoding='utf-8') as stream:
        json.dump(receipt, stream, indent=2)
        stream.write('\n')
    os.chmod(temp, 0o644)
    os.replace(temp, dest)
finally:
    if os.path.exists(temp):
        os.unlink(temp)
PY
test "$(stat -c '%U:%G:%a' "$build_root")" = root:root:700
