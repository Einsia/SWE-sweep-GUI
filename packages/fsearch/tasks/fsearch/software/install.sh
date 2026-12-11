#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=4126f3ba3d6f42e4aa490bceea076c747a3a9f6b3140926972b06a0b5cdeec00
binary_sha=4b291d108fe28cf17a1d1dd5d8dd2d6dbd29967ed249a7a474df1bdce3df8e5c
pin=4ac34625b921187e685a9da3dcb0a67e8b3cbe08
private=/var/lib/swe-gui/build/fsearch
app=/opt/swe-gui/apps/fsearch
bin=/opt/swe-gui/bin/fsearch

[[ "$(id -u)" == 0 ]] || { printf 'FSearch installer requires root\n' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { printf 'FSearch requires x86_64\n' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { printf 'FSearch requires Ubuntu 22.04\n' >&2; exit 1; }
[[ -f "$archive" ]] || { printf 'Missing fixed runtime asset\n' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

install -d -o root -g root -m 0700 "$private"
install -d -o root -g root -m 0755 "$app" /opt/swe-gui/bin

# The archive contains only the selected public installed runtime. Its source
# identity is bound by the recorded build receipt and the checked binary hash.
stage="$(mktemp -d "$private/stage.XXXXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
tar -xzf "$archive" -C "$stage" --no-same-owner
runtime="$stage/opt/swe-gui/app"
[[ -x "$runtime/bin/fsearch" ]] || { printf 'Archive lacks FSearch binary\n' >&2; exit 1; }
printf '%s  %s\n' "$binary_sha" "$runtime/bin/fsearch" | sha256sum --status --check -

export DEBIAN_FRONTEND=noninteractive
apt-get -o Dir::Etc::sourceparts=- update -qq
apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  libgtk-3-0 libglib2.0-0 libpcre2-8-0 libicu70 libxml2 libsqlite3-0 \
  libgdk-pixbuf-2.0-0 libpango-1.0-0 libcairo2 shared-mime-info

cp -a "$runtime/." "$app/"
# The fixed binary embeds /opt/swe-gui/app/share/locale for translations.
if [[ -e /opt/swe-gui/app || -L /opt/swe-gui/app ]]; then
  [[ -L /opt/swe-gui/app && "$(readlink /opt/swe-gui/app)" == "$app" ]] || {
    printf 'Conflicting original runtime prefix\n' >&2
    exit 1
  }
else
  ln -s "$app" /opt/swe-gui/app
fi
desktop="$app/share/applications/io.github.cboxdoerfer.FSearch.desktop"
grep -Fxq 'Exec=fsearch' "$desktop"
grep -Fxq 'TryExec=fsearch' "$desktop"
sed -i \
  -e 's|^Exec=fsearch$|Exec=/opt/swe-gui/bin/fsearch|' \
  -e 's|^TryExec=fsearch$|TryExec=/opt/swe-gui/bin/fsearch|' \
  "$desktop"
chmod -R a+rX "$app"
install -m 0755 "$script_dir/launcher.sh" "$bin"
printf '%s  %s\n' "$binary_sha" "$app/bin/fsearch" | sha256sum --status --check -
ldd "$app/bin/fsearch" > "$private/ldd.txt"
if grep -q 'not found' "$private/ldd.txt"; then
  printf 'Unresolved runtime library; see %s\n' "$private/ldd.txt" >&2
  exit 1
fi
"$app/bin/fsearch" --version > "$private/version.txt"
python3 - "$app/install-receipt.json" "$pin" "$binary_sha" "$archive_sha" "$private/version.txt" <<'PY'
import datetime
import json
from pathlib import Path
import sys

receipt, pin, binary_sha, archive_sha, version_file = sys.argv[1:]
version = Path(version_file).read_text(encoding="utf-8").strip()
Path(receipt).write_text(json.dumps({
    "app": "fsearch", "status": "installed", "build_result": "success",
    "source_commit": pin, "version": version,
    "binary_sha256": binary_sha, "runtime_archive_sha256": archive_sha,
    "binary_path": "/opt/swe-gui/apps/fsearch/bin/fsearch",
    "entrypoint": "/opt/swe-gui/bin/fsearch",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat()
}, indent=2) + "\n", encoding="utf-8")
PY
chmod 0644 "$app/install-receipt.json"
