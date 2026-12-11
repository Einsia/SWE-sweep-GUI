#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/copyq
compat_root=/opt/swe-gui/app
bin_root=/opt/swe-gui/bin
manual_root=/opt/swe-gui/manuals/copyq
build_root=/var/lib/swe-gui/build/copyq
archive="$script_dir/assets/runtime-bundle.tar.gz"
pin=6c30e5cafdee7d1bae0c6a1b0d7f9bf90da89fcc
archive_sha=7b5b54a940ad66659c78207cc444727d8808436d505f94ba65ba23b45ef613d0
binary_sha=e6cca7c04d9c91a916af5613daede20fdfa146ead90e91e5c7c8d6c8ef856c00

die() { printf 'CopyQ install: %s\n' "$*" >&2; exit 1; }
[[ "$(id -u)" == 0 ]] || die 'root is required'
[[ "$(uname -m)" == x86_64 ]] || die 'x86_64 is required'
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || die 'Ubuntu 22.04 is required'
[[ -f "$archive" ]] || die 'frozen runtime bundle is missing'
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check - || die 'runtime bundle hash mismatch'

# The frozen binary embeds this original prefix for plugins, themes and translations.
if [[ -L "$compat_root" ]]; then
  [[ "$(readlink -f -- "$compat_root")" == "$app_root" ]] || die 'original build prefix points to a different app'
elif [[ -e "$compat_root" ]]; then
  die 'original build prefix is occupied by a different installation'
fi

[[ ! -L "$app_root" ]] || die 'CopyQ install directory must not be a symlink'
if [[ -e "$app_root" ]]; then
  [[ -x "$app_root/bin/copyq" ]] || die 'existing CopyQ directory has no executable'
  printf '%s  %s\n' "$binary_sha" "$app_root/bin/copyq" | sha256sum --status --check - || die 'existing CopyQ binary differs'
  if [[ -f "$app_root/install-receipt.json" ]]; then
    python3 - "$app_root/install-receipt.json" "$pin" <<'PY'
import json, sys
receipt = json.load(open(sys.argv[1], encoding='utf-8'))
assert receipt['app'] == 'copyq' and receipt['source_commit'] == sys.argv[2] and receipt['build_result'] == 'success'
PY
    [[ -x "$bin_root/copyq" ]] || die 'existing launcher is missing'
    [[ -L "$compat_root" ]] || ln -s -- "$app_root" "$compat_root"
    chmod 0755 "$app_root"
    exit 0
  fi
else

  export DEBIAN_FRONTEND=noninteractive
  apt-get -o Dir::Etc::sourceparts=- update
  apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
    libkf5notifications5 libxtst6 libx11-6 libqt5dbus5 libqt5x11extras5 \
    libqt5svg5 libqt5qml5 libqt5waylandclient5 libwayland-client0 \
    libqt5widgets5 libqt5gui5 libqt5network5 libqt5core5a qtwayland5

  install -d -o root -g root -m 0700 "$build_root"
  install -d -o root -g root -m 0755 "$(dirname "$app_root")" "$bin_root" "$manual_root"
  stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
  trap 'rm -rf -- "$stage"' EXIT
  tar -xzf "$archive" --strip-components=3 -C "$stage" opt/swe-gui/app
  [[ -x "$stage/bin/copyq" ]] || die 'bundle has no CopyQ executable'
  printf '%s  %s\n' "$binary_sha" "$stage/bin/copyq" | sha256sum --status --check - || die 'bundle binary differs from observed fixed build'
  mv -- "$stage" "$app_root"
  chmod 0755 "$app_root"
  trap - EXIT
fi
[[ -L "$compat_root" ]] || ln -s -- "$app_root" "$compat_root"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/copyq"
tar -xzf "$script_dir/manuals.tar.gz" -C "$manual_root"
version="$("$app_root/bin/copyq" --version | head -n 1)"
[[ "$version" == *13.0.0* ]] || die "unexpected CopyQ version: $version"
python3 - "$app_root/install-receipt.json" "$pin" "$version" "$archive_sha" "$binary_sha" <<'PY'
import datetime, hashlib, json, os, pathlib, sys, tempfile
path = pathlib.Path(sys.argv[1])
receipt = {
    'app': 'copyq', 'build_result': 'success', 'status': 'installed',
    'source_commit': sys.argv[2], 'version': sys.argv[3],
    'runtime_archive_sha256': sys.argv[4], 'binary_sha256': sys.argv[5],
    'build_identity': 'frozen 2026-11-17 fixed-pin source build runtime bundle',
    'installed_at_utc': datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
fd, name = tempfile.mkstemp(prefix='.install-receipt-', dir=path.parent)
try:
    with os.fdopen(fd, 'w', encoding='utf-8') as stream:
        json.dump(receipt, stream, indent=2)
        stream.write('\n')
    os.chmod(name, 0o644)
    os.replace(name, path)
finally:
    if os.path.exists(name):
        os.unlink(name)
PY
