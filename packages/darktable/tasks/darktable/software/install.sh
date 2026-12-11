#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

app=darktable
pin=03eff7533cec65d96d755ee6832cdf53013d4937
archive_sha=c8190f4e73589ef0a7deb0fb2887656e705d0aea9d8aead86993f7b23572753b
binary_sha=d21d12883852624e57b297038b0d0442b86da0a6a9fe468f5b1ce5811650804d
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
app_root=/opt/swe-gui/apps/darktable
build_root=/var/lib/swe-gui/build/darktable
bin_root=/opt/swe-gui/bin

[[ "$(id -u)" == 0 ]] || { echo 'darktable install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'darktable runtime requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'darktable runtime requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"

# These are runtime shared libraries for the frozen Ubuntu 22.04 binary.
# guest_setup.sh provides an Ubuntu-only apt source for the pinned AMI.
/opt/swe-gui/bin/apt-build update -qq
/opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  libgtk-3-0 libglib2.0-0 libjson-glib-1.0-0 libpugixml1v5 libpotrace0 \
  libexiv2-27 liblensfun1 libraw20 libsecret-1-0 libgphoto2-6 libcolord2 \
  libarchive13 libopenexr25 librsvg2-2 libsqlite3-0 liblcms2-2 libtiff5 \
  libjpeg8 libcurl4 libxml2 libpng16-16 libwebp7 > "$build_root/apt.log" 2>&1

if [[ -e /opt/swe-gui/app && ! -L /opt/swe-gui/app ]]; then
  echo '/opt/swe-gui/app already contains another installation' >&2
  exit 1
fi
if [[ -L /opt/swe-gui/app && "$(readlink /opt/swe-gui/app)" != "$app_root" ]]; then
  echo '/opt/swe-gui/app is bound to another installation' >&2
  exit 1
fi
tar -xzf "$archive" -C "$app_root" --strip-components=3 --no-same-owner
[[ -x "$app_root/bin/darktable" && -x "$app_root/bin/darktable-cli" ]]
printf '%s  %s\n' "$binary_sha" "$app_root/bin/darktable" | sha256sum --status --check -
[[ -L /opt/swe-gui/app ]] || ln -s "$app_root" /opt/swe-gui/app
install -o root -g root -m 0755 "$script_dir/launcher.sh" "$bin_root/darktable"
# This pinned binary prints its version and exits with status 1.
version_status=0
version_output="$($bin_root/darktable --version 2>&1)" || version_status=$?
[[ "$version_status" == 0 || "$version_status" == 1 ]]
version=""
while IFS= read -r line; do
  if [[ "$line" == darktable\ 03eff75* ]]; then
    version="$line"
    break
  fi
done <<< "$version_output"
[[ -n "$version" ]] || { echo "unexpected darktable version output: $version_output" >&2; exit 1; }
python3 - "$app_root/install-receipt.json" "$version" "$pin" "$archive_sha" "$binary_sha" <<'PY'
import datetime
import json
import pathlib
import sys

receipt, version, pin, archive_sha, binary_sha = sys.argv[1:]
data = {
    "app": "darktable", "build_result": "success", "source_commit": pin,
    "version": version, "runtime_archive_sha256": archive_sha,
    "binary_sha256": binary_sha, "binary_path": "/opt/swe-gui/apps/darktable/bin/darktable",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "build_origin": "frozen-source-build-runtime-reuse",
}
pathlib.Path(receipt).write_text(json.dumps(data, indent=2) + "\n")
PY
chmod 0644 "$app_root/install-receipt.json"
