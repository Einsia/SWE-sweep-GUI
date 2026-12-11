#!/usr/bin/env bash
set -Eeuo pipefail
umask 077
trap 'code=$?; printf "TeXstudio install failed at line %s (exit %s): %s\n" "$LINENO" "$code" "$BASH_COMMAND" >&2' ERR

here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/texstudio
build_root=/var/lib/swe-gui/build/texstudio
bin_root=/opt/swe-gui/bin
archive="$here/assets/fixed-runtime.tar.gz"
pin=29e4e86698219bed7552e3b72fb4d9391e8a4779
archive_sha=84e0a75d101b2a7c67ab038ddb988fd59b5674dc8230228704601e5fdce75ea8
binary_sha=9a0227c6ccd39694db804c72a7e52f1795ffcddb4724321b859e5f47df7beb3f

[[ "$(id -u)" == 0 ]] || { echo 'Run as root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
echo 'TeXstudio install: archive verified' >&2

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
if [[ ! -x "$app_root/bin/texstudio" ]] || ! printf '%s  %s\n' "$binary_sha" "$app_root/bin/texstudio" | sha256sum --status --check -; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq -o Dir::Etc::sourcelist=/etc/apt/sources.list -o Dir::Etc::sourceparts=-
  apt-get install -y --no-install-recommends \
    libqt5svg5 libqt5xml5 libqt5qml5 libqt5concurrent5 libqt5dbus5 \
    libqt5printsupport5 libqt5multimedia5 libqt5multimediawidgets5 libqt5sql5-sqlite \
    libpoppler-qt5-1 libhunspell-1.7-0 libquazip5-1 zlib1g libx11-6 \
    libxkbcommon0 texlive-latex-base texlive-xetex poppler-utils \
    okular mythes-en-us git
  echo 'TeXstudio install: dependencies installed' >&2
  tar -xzf "$archive" --strip-components=3 -C "$app_root" opt/swe-gui/app
  echo 'TeXstudio install: runtime extracted' >&2
  chmod -R a+rX "$app_root"
fi
printf '%s  %s\n' "$binary_sha" "$app_root/bin/texstudio" | sha256sum --status --check -
echo 'TeXstudio install: binary verified' >&2
install -m 0755 "$here/launcher.sh" "$bin_root/texstudio"
ldd "$app_root/bin/texstudio" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  cat "$build_root/ldd.txt" >&2
  echo 'TeXstudio install: linked library missing' >&2
  exit 1
fi
if version_output="$(QT_QPA_PLATFORM=offscreen "$app_root/bin/texstudio" --version 2>&1)"; then
  :
else
  code=$?
  printf 'TeXstudio version check failed (exit %s): %s\n' "$code" "$version_output" >&2
  exit "$code"
fi
version="$(printf '%s\n' "$version_output" | grep -m1 '^TeXstudio ')"
[[ "$version" == 'TeXstudio 4.9.8 (0.0.0++)' ]] || { echo "Wrong version: $version" >&2; exit 1; }
echo 'TeXstudio install: version verified' >&2
echo 'TeXstudio install: linked libraries verified' >&2
python3 - "$app_root/install-receipt.json" "$pin" "$version" "$binary_sha" "$archive_sha" <<'PY'
import datetime, json, sys
receipt = {
    "app": "texstudio", "build_result": "success", "status": "installed",
    "source_commit": sys.argv[2], "version": sys.argv[3],
    "binary_path": "/opt/swe-gui/apps/texstudio/bin/texstudio",
    "binary_sha256": sys.argv[4], "runtime_archive_sha256": sys.argv[5],
    "entrypoint": "/opt/swe-gui/bin/texstudio",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "build_identity": "public runtime from historical accepted fixed-pin build bundled build",
}
with open(sys.argv[1], "w", encoding="utf-8") as stream:
    json.dump(receipt, stream, indent=2)
    stream.write("\n")
PY
chmod 0644 "$app_root/install-receipt.json"
