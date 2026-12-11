#!/usr/bin/env bash
set -euo pipefail

app=wxmaxima
pin=4a828c8311e1dc7f79bd506381dac417d0e9ed3e
archive_sha=4d895da4dd2b98397d198fd2f3deadf89457b5b2ef3211aca4705e6ed3c3c63b
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
archive="$script_dir/assets/runtime-bundle.tar.gz"
build_root=/var/lib/swe-gui/build/wxmaxima
install_root=/opt/swe-gui/apps/wxmaxima
entrypoint=/opt/swe-gui/bin/wxmaxima

test "$(id -u)" -eq 0
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum -c -
export DEBIAN_FRONTEND=noninteractive
[[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
/opt/swe-gui/bin/apt-build update
/opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  maxima=5.45.1-8 maxima-share=5.45.1-8 libgtk-3-0 libwebkit2gtk-4.0-37 libfribidi0 \
  libjpeg-turbo8 libpng16-16 libtiff5 libexpat1 libgstreamer1.0-0 \
  gnuplot-x11 ca-certificates

test "$(maxima --version)" = 'Maxima 5.45.1'
test -f /usr/share/maxima/5.45.1/share/stringproc/stringproc.mac
install -d -m 0700 "$build_root"
install -d -m 0755 /opt/swe-gui/apps /opt/swe-gui/bin
stage=$(mktemp -d "$build_root/stage.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
tar -xzf "$archive" -C "$stage" --strip-components=3
test -x "$stage/bin/wxmaxima"
test -f "$stage/share/doc/wxmaxima/wxmaxima.html"
test -e "$stage/wx/lib/libwx_gtk3u_html-3.2.so.0"
test ! -e "$install_root"
mv -- "$stage" "$install_root"
trap - EXIT
chmod 0755 "$install_root"
install -m 0755 "$script_dir/launcher.sh" "$entrypoint"
LD_LIBRARY_PATH="$install_root/wx/lib" ldd "$install_root/bin/wxmaxima" | tee "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  echo 'wxMaxima runtime dependency missing' >&2
  exit 1
fi
install -d -m 0755 "$install_root/manuals"
tar -xzf "$script_dir/manuals.tar.gz" -C "$install_root/manuals"
printf '{"app":"%s","build_result":"success","source_commit":"%s","version":"%s","runtime_sha256":"%s","source_build_attempt":"%s"}\n' \
  "$app" "$pin" '26.10.0' "$archive_sha" '235c8112ed964fe182d477128012717a' \
  > "$install_root/install-receipt.json"
chmod 0644 "$install_root/install-receipt.json"
