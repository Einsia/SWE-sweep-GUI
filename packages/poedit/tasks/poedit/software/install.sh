#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/poedit
app_root=/opt/swe-gui/apps/poedit
compiled_root=/opt/swe-gui/app
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/fixed-runtime.tar.gz"
pin=c4fe890ef72c8c8cbc6b9b8cc1784dba10447798
archive_sha=edcb665153d9aa47afaed37a0863ea9f7b04fd2b5002542973982afad1d45918
binary_sha=ce3564b304d09ba2f23904066a5a7e83b82b93c1e2d1342eb7bdc219e9116d28

[[ "$(id -u)" == 0 ]] || { echo 'Poedit installer requires root' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 && "$(uname -m)" == x86_64 ]] || {
  echo 'Poedit runtime requires Ubuntu 22.04 x86_64' >&2; exit 1;
}
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

/opt/swe-gui/bin/apt-build update -qq
/opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  ca-certificates python3 gettext libgtk-3-0 libwebkit2gtk-4.0-37 libjpeg-turbo8 \
  libpng16-16 libtiff5 libexpat1 libboost-system1.74.0 libboost-thread1.74.0 \
  libboost-filesystem1.74.0 libboost-iostreams1.74.0 libboost-regex1.74.0 \
  libpcre3 libpcre2-32-0 libsm6 libxtst6 libicu70 liblucene++0v5 \
  libpugixml1v5 libgtkspell3-3-0 libsecret-1-0

# The frozen, public runtime archive is the same fixed-build artifact recorded
# by the historical source-build receipt; the package installs its exact bytes.
# Keep the installed tree runtime-only: the source-build archive also carries
# wxWidgets headers and build tooling, which the blind QA account can read.
tar -xzf "$archive" -C "$app_root" --strip-components=3 \
  --exclude='opt/swe-gui/app/wx/include' \
  --exclude='opt/swe-gui/app/wx/lib/wx/include' \
  --exclude='opt/swe-gui/app/wx/lib/wx/config' \
  --exclude='opt/swe-gui/app/wx/bin' \
  --exclude='opt/swe-gui/app/wx/share/bakefile' \
  --exclude='opt/swe-gui/app/wx/share/aclocal'
test -x "$app_root/bin/poedit"
for excluded in \
  wx/include wx/lib/wx/include wx/lib/wx/config wx/bin \
  wx/share/bakefile wx/share/aclocal; do
  test ! -e "$app_root/$excluded"
done
printf '%s  %s\n' "$binary_sha" "$app_root/bin/poedit" | sha256sum --status --check -
# The frozen binary and wx support files were built with this absolute prefix.
if [[ -e "$compiled_root" || -L "$compiled_root" ]]; then
  [[ -L "$compiled_root" && "$(readlink -- "$compiled_root")" == "$app_root" ]] || {
    echo "Compiled Poedit prefix conflicts with an existing path: $compiled_root" >&2
    exit 1
  }
else
  ln -s "$app_root" "$compiled_root"
fi
install -m 0755 "$script_dir/launcher.sh" "$bin_root/poedit"
LD_LIBRARY_PATH="$app_root/wx/lib" ldd "$app_root/bin/poedit" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  echo "Unresolved Poedit runtime dependency; see $build_root/ldd.txt" >&2
  exit 1
fi

python3 - "$app_root/install-receipt.json" "$pin" "$archive_sha" "$binary_sha" <<'PY'
import datetime
import json
from pathlib import Path
import sys

receipt = {
    "app": "poedit", "status": "installed", "build_result": "success",
    "source_commit": sys.argv[2], "software_commit": sys.argv[2],
    "version": "3.6.3", "runtime_archive_sha256": sys.argv[3],
    "binary_sha256": sys.argv[4], "binary_path": "/opt/swe-gui/apps/poedit/bin/poedit",
    "entrypoint": "/opt/swe-gui/bin/poedit",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
Path(sys.argv[1]).write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
PY
chmod 0644 "$app_root/install-receipt.json"
