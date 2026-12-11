#!/usr/bin/env bash
set -Eeuo pipefail

slug=xournalpp
pin=199ccc6e47d6d4aa162db617d4d7c4210ab8ee57
archive_hash=841679e4da388915741aa31f9aef5ec22a961bb162be364e60ad844aa592e29a
binary_hash=735423fa83fa9823b09a499315439323b87652e912f4f717fd02e134098f160a
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
archive="$script_dir/assets/runtime-bundle.tar.gz"
target="/opt/swe-gui/apps/$slug"
build_dir="/var/lib/swe-gui/build/$slug"

test "$(id -u)" -eq 0
printf '%s  %s\n' "$archive_hash" "$archive" | sha256sum -c -
test -x /opt/swe-gui/bin/apt-build
/opt/swe-gui/bin/apt-build update -qq
/opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  libgtk-3-0 libpoppler-glib8 libxml2 libportaudio2 libportaudiocpp0 libsndfile1 libzip4 \
  librsvg2-2 libgtksourceview-4-0 libxi6 libqpdf28 liblua5.4-0 \
  texlive-latex-base texlive-latex-extra

install -d -m 0700 "$build_dir"
test ! -e "$build_dir/runtime-unpack"
mkdir "$build_dir/runtime-unpack"
tar -xzf "$archive" -C "$build_dir/runtime-unpack"
staged="$build_dir/runtime-unpack/app"
test -x "$staged/bin/xournalpp"
printf '%s  %s\n' "$binary_hash" "$staged/bin/xournalpp" | sha256sum -c -
test ! -e "$target"
install -d /opt/swe-gui/apps /opt/swe-gui/bin
mv "$staged" "$target"

# The fixed binary embeds its original install prefix for resource lookup.
test ! -e /opt/swe-gui/app
ln -s "$target" /opt/swe-gui/app
ln -s "$target/bin/xournalpp" "/opt/swe-gui/bin/$slug"
test -f "$target/share/xournalpp/resources/default_template.tex"
kpsewhich standalone.cls | grep -q '/standalone.cls$'
ldd "$target/bin/xournalpp" | tee "$build_dir/ldd.txt"
if grep -q 'not found' "$build_dir/ldd.txt"; then exit 1; fi
version_output=$("/opt/swe-gui/bin/$slug" --version 2>&1)
version=$(printf '%s\n' "$version_output" | awk '/^xournalpp 1[.]3[.]6~dev [(]199ccc6e / { print; exit }')
test -n "$version"
APP_SLUG="$slug" APP_PIN="$pin" APP_VERSION="$version" APP_BINARY_HASH="$binary_hash" \
  python3 - "$target/install-receipt.json" <<'PY'
import json, os, pathlib, sys
pathlib.Path(sys.argv[1]).write_text(json.dumps({
    "app": os.environ["APP_SLUG"],
    "build_result": "success",
    "source_commit": os.environ["APP_PIN"],
    "version": os.environ["APP_VERSION"],
    "binary_sha256": os.environ["APP_BINARY_HASH"],
    "origin": "source rebuild at the pinned commit"
}, indent=2) + "\n", encoding="utf-8")
PY
rm -r "$build_dir/runtime-unpack"
