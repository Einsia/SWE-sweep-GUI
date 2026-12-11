#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/zettlr
build_root=/var/lib/swe-gui/build/zettlr
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/runtime-bundle.tar.gz"
archive_sha=5968a0a28156514038085e115b49312b77f6bac28d8a133334dbc2ff62d694c3
lt_archive="$script_dir/assets/LanguageTool-6.6.zip"
lt_sha=53600506b399bb5ffe1e4c8dec794fd378212f14aaf38ccef9b6f89314d11631
jre_archive="$script_dir/assets/OpenJDK17U-jre_x64_linux_hotspot_17.0.21.1_2.tar.gz"
jre_sha=5a092a0bc21de4c3d855480edd7945be9cfe157b38cdb84dac280511893bb009
source_commit=4f0d60727dc061f2888b3961c6b35e5b528cef17

[[ "$(id -u)" == 0 ]] || { echo 'Zettlr install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Zettlr runtime requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || {
  echo 'Zettlr runtime was tested on Ubuntu 22.04' >&2; exit 1;
}
[[ -f "$archive" ]] || { echo 'Frozen Zettlr runtime missing' >&2; exit 1; }
[[ -f "$lt_archive" && -f "$jre_archive" ]] || { echo 'Offline language dependencies missing' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
printf '%s  %s\n' "$lt_sha" "$lt_archive" | sha256sum --status --check -
printf '%s  %s\n' "$jre_sha" "$jre_archive" | sha256sum --status --check -

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"

/opt/swe-gui/bin/apt-build update -qq
/opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  ca-certificates libgtk-3-0 libnss3 libxss1 libxtst6 libasound2 libgbm1 \
  libdrm2 libxkbcommon0 libsecret-1-0 libnotify4 libatspi2.0-0 xclip

work="$(mktemp -d "$build_root/work.XXXXXXXX")"
tar -xzf "$archive" -C "$work"
runtime="$work/opt/swe-gui/app/runtime"
[[ -x "$runtime/Zettlr" && -f "$runtime/resources/app.asar" ]] || {
  echo 'Frozen Zettlr archive lacks executable or app.asar' >&2; exit 1;
}

install -d -m 0755 "$app_root/runtime"
cp -a "$runtime/." "$app_root/runtime/"
chmod -R a+rX "$app_root/runtime"
chmod 4755 "$app_root/runtime/chrome-sandbox"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/zettlr"
install -m 0644 "$script_dir/README.md" "$app_root/README.md"
install -d -m 0755 "$app_root/tools"
install -m 0755 "$script_dir/lt_request_recorder.py" "$app_root/tools/lt_request_recorder.py"
install -m 0755 "$script_dir/lt_service.sh" "$app_root/tools/lt_service.sh"

python3 -m zipfile -e "$lt_archive" "$work"
[[ -f "$work/LanguageTool-6.6/languagetool-server.jar" ]] || {
  echo 'LanguageTool archive lacks the server JAR' >&2; exit 1;
}
install -d -m 0755 "$app_root/languagetool" "$app_root/jre17"
cp -a "$work/LanguageTool-6.6/." "$app_root/languagetool/"
tar -xzf "$jre_archive" -C "$app_root/jre17" --strip-components=1 \
  --no-same-owner --no-same-permissions
[[ -x "$app_root/jre17/bin/java" && -f "$app_root/jre17/release" ]] || {
  echo 'JRE archive lacks java or version metadata' >&2; exit 1;
}
grep -q '^JAVA_VERSION="17\.' "$app_root/jre17/release" || {
  echo 'Offline JRE is not Java 17' >&2; exit 1;
}
chmod -R a+rX "$app_root/languagetool" "$app_root/jre17"
ldd "$app_root/runtime/Zettlr" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  echo "Unresolved Zettlr libraries; see $build_root/ldd.txt" >&2
  exit 1
fi

binary_sha="$(sha256sum "$app_root/runtime/Zettlr" | cut -d ' ' -f 1)"
asar_sha="$(sha256sum "$app_root/runtime/resources/app.asar" | cut -d ' ' -f 1)"
python3 - "$app_root/install-receipt.json" "$source_commit" "$archive_sha" "$binary_sha" "$asar_sha" "$lt_sha" "$jre_sha" <<'PY'
import datetime
import json
import sys

path, commit, archive, binary, asar, lt_archive, jre_archive = sys.argv[1:]
record = {
    "app": "zettlr", "build_result": "success", "status": "installed",
    "source_commit": commit, "version": "4.6.0",
    "build_identity": "bundled build",
    "runtime_archive_sha256": archive, "binary_sha256": binary,
    "app_asar_sha256": asar, "entrypoint": "/opt/swe-gui/bin/zettlr",
    "languagetool_archive_sha256": lt_archive,
    "jre17_archive_sha256": jre_archive,
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
with open(path, "w", encoding="utf-8") as handle:
    json.dump(record, handle, indent=2)
    handle.write("\n")
PY
chmod 0644 "$app_root/install-receipt.json"
rm -r -- "$work"
