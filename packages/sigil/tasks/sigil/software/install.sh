#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
sample="$script_dir/assets/garden.epub"
archive_sha=1ee5a00d1c066c849ba11498afad3f7181864a542856c7a1fb7a0621de5d4e94
sample_sha=2db2c864be5de670a7e99888da375c03f8e62f688010dcab35b3ac3f8c509296
binary_sha=ec0bbbc299809df5c3ab82bd9105625ae376fdc2df36f07119e0533ee241534f
pin=6a21ddbe124dd10d5a9d72d24e818259206e6f65
app_root=/opt/swe-gui/apps/sigil
build_root=/var/lib/swe-gui/build/sigil
bin_root=/opt/swe-gui/bin

[[ "$(id -u)" == 0 ]] || { echo 'Sigil install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Sigil package requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Sigil package requires Ubuntu 22.04' >&2; exit 1; }
[[ -f "$archive" ]] || { echo 'Fixed Sigil runtime archive is missing' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
printf '%s  %s\n' "$sample_sha" "$sample" | sha256sum --status --check -

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"

# The frozen binary has an absolute RPATH for its original build prefix.
if [[ -e /opt/swe-gui/app || -L /opt/swe-gui/app ]]; then
  [[ -L /opt/swe-gui/app && "$(readlink /opt/swe-gui/app)" == "$app_root" ]] || {
    echo 'Another application owns /opt/swe-gui/app' >&2; exit 1;
  }
else
  ln -s "$app_root" /opt/swe-gui/app
fi

[[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
/opt/swe-gui/bin/apt-build update -qq
DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  python3 python3-lxml python3-six python3-css-parser python3-dulwich \
  python3-pil tesseract-ocr-eng \
  libhunspell-1.7-0 libpcre2-16-0 libminizip1 zlib1g libgl1 libegl1 \
  libopengl0 libnss3 libxss1 libxtst6 libasound2 libxkbcommon-x11-0 \
  libxcb-cursor0 libxcb-xinerama0 libxcb-keysyms1 libxcb-image0 \
  libxcb-render-util0 libxcb-icccm4 libxcb-randr0 libxcb-shape0 \
  libxcb-xfixes0 libxcb-sync1 libxcb-xinput0 libpulse0 \
  libpython3.10 libatomic1 libxcomposite1 libxdamage1 libxi6 \
  libxrandr2 libxrender1 libfontconfig1 libxkbfile1

if [[ ! -x "$app_root/lib/sigil/sigil" ]] || ! printf '%s  %s\n' "$binary_sha" "$app_root/lib/sigil/sigil" | sha256sum --status --check -; then
  stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
  tar -xzf "$archive" -C "$stage"
  [[ -x "$stage/opt/swe-gui/app/bin/sigil" && -x "$stage/opt/swe-gui/app/lib/sigil/sigil" ]] || { echo 'Runtime archive lacks Sigil' >&2; exit 1; }
  printf '%s  %s\n' "$binary_sha" "$stage/opt/swe-gui/app/lib/sigil/sigil" | sha256sum --status --check -
  cp -a "$stage/opt/swe-gui/app/." "$app_root/"
  rm -rf -- "$stage"
fi

printf '%s  %s\n' "$binary_sha" "$app_root/lib/sigil/sigil" | sha256sum --status --check -
install -m 0755 "$script_dir/launcher.sh" "$bin_root/sigil"
install -d -o qa -g qa -m 0755 /home/qa/work
install -o qa -g qa -m 0644 "$sample" /home/qa/work/garden.epub
ldd "$app_root/lib/sigil/sigil" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  echo 'Sigil binary has unresolved shared-library dependencies' >&2
  exit 1
fi
ldd "$app_root/qt/6.7.2/gcc_64/plugins/platforms/libqxcb.so" > "$build_root/ldd-xcb.txt"
if grep -q 'not found' "$build_root/ldd-xcb.txt"; then
  echo 'Sigil Qt platform plugin has unresolved shared-library dependencies' >&2
  exit 1
fi

python3 - "$app_root/install-receipt.json" "$pin" "$archive_sha" "$binary_sha" <<'PY'
import datetime
import json
from pathlib import Path
import sys

path = Path(sys.argv[1])
receipt = {
    "app": "sigil",
    "build_result": "success",
    "source_commit": sys.argv[2],
    "version": "2.8.0",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "runtime_archive_sha256": sys.argv[3],
    "binary_sha256": sys.argv[4],
    "build_receipt_sha256": "b65a21f683ecb3ded7ec1bcac0e3754a94d4b9b78c43097844238fbe0b3f6ecb",
    "entrypoint": "/opt/swe-gui/bin/sigil",
}
path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
path.chmod(0o644)
PY
