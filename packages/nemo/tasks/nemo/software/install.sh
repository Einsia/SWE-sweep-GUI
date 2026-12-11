#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/nemo
build_root=/var/lib/swe-gui/build/nemo
archive="$script_dir/assets/pinned-runtime.tar.gz"
archive_sha=6eb1609ad15d6049444ddee79d0728a7b29eeb5644a6be333bb6bd94e468b5ad
binary_sha=71a7b63d8ff37dea9ade8c7ebcede23720901195f6d25f7b586381b67506bb5c
pin=390db04056b9add0638378af7af9498ce805996f

[[ "$(id -u)" == 0 ]] || { echo 'Nemo install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Nemo requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Nemo requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum -c -

export DEBIAN_FRONTEND=noninteractive
# The base desktop image has optional third-party apt sources whose keys may
# expire independently of Ubuntu; Nemo's dependencies come from Ubuntu.
apt-get update -o Dir::Etc::sourcelist=sources.list -o Dir::Etc::sourceparts=-
apt-get install -y --no-install-recommends \
  libgtk-3-0 libgail-3-0 libcinnamon-desktop4 cinnamon-desktop-data \
  libxapp1 libexempi8 libexif12 libgsf-1-114 libjson-glib-1.0-0 gir1.2-xapp-1.0 \
  gir1.2-cinnamondesktop-3.0 python3-gi gvfs xdg-utils \
  shared-mime-info desktop-file-utils

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" /opt/swe-gui/bin
tar -xzf "$archive" -C "$app_root" --strip-components=3
printf '%s  %s\n' "$binary_sha" "$app_root/bin/nemo" | sha256sum -c -

# The frozen binary was built with /opt/swe-gui/app as its Meson prefix.
if [[ -e /opt/swe-gui/app && ! -L /opt/swe-gui/app ]]; then
  echo '/opt/swe-gui/app already exists and is not this package alias' >&2
  exit 1
fi
ln -sfn apps/nemo /opt/swe-gui/app
install -m 0755 "$script_dir/launcher.sh" /opt/swe-gui/bin/nemo
install -d -m 0755 "$app_root/manuals"
tar -xzf "$script_dir/manuals.tar.gz" -C "$app_root/manuals"
dpkg-query -W -f='${Package}\t${Version}\n' > "$build_root/dpkg-versions.tsv"

python3 - "$app_root/install-receipt.json" "$app_root/bin/nemo" "$pin" "$archive_sha" <<'PY'
import hashlib
import json
from datetime import datetime, timezone
from pathlib import Path
import sys

receipt_path, binary_path = map(Path, sys.argv[1:3])
receipt = {
    'app': 'nemo',
    'build_result': 'success',
    'source_commit': sys.argv[3],
    'version': '6.8.3',
    'installed_at_utc': datetime.now(timezone.utc).isoformat(),
    'binary_path': str(binary_path),
    'binary_sha256': hashlib.sha256(binary_path.read_bytes()).hexdigest(),
    'runtime_archive_sha256': sys.argv[4],
    'build_origin': 'frozen bundled build bundled build',
    'dependency_record': '/var/lib/swe-gui/build/nemo/dpkg-versions.tsv',
}
receipt_path.write_text(json.dumps(receipt, indent=2) + '\n', encoding='utf-8')
receipt_path.chmod(0o644)
PY
