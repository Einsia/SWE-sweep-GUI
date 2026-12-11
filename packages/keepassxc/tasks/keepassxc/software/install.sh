#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app=keepassxc
pin=f218280c07eb25d5a3b7d3419b846d0ed4de472d
archive="$script_dir/assets/fixed-runtime.tar.gz"
archive_sha=149bf9cba48e9ee8b6644f743b32db469cffbe2ced65dc161ba7f7631117af6d
demo_sha=8d3fb92bd71c0f639641916a6c3dcab244b238656cf3052d9142f8991b8d0f85
build_root=/var/lib/swe-gui/build/keepassxc
app_root=/opt/swe-gui/apps/keepassxc
manual_root=/opt/swe-gui/manuals/keepassxc

[[ "$(id -u)" == 0 ]] || { echo 'KeePassXC install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'KeePassXC package requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'KeePassXC package requires Ubuntu 22.04' >&2; exit 1; }
[[ "$(sha256sum "$archive" | cut -d ' ' -f1)" == "$archive_sha" ]] || { echo 'Runtime archive hash mismatch' >&2; exit 1; }
[[ "$(sha256sum "$script_dir/assets/keepassxc-demo.kdbx" | cut -d ' ' -f1)" == "$demo_sha" ]] || { echo 'Demo input hash mismatch' >&2; exit 1; }
python3 - "$script_dir/assets/runtime.json" "$pin" "$archive_sha" <<'PY'
import json, sys
receipt = json.load(open(sys.argv[1], encoding='utf-8'))
if not (receipt.get('status') == 'passed'
        and receipt.get('commit_sha') == sys.argv[2]
        and receipt.get('observed_commit_sha') == sys.argv[2]
        and receipt.get('public_runtime', {}).get('sha256') == sys.argv[3]):
    raise SystemExit('Selected build receipt does not bind this runtime to the fixed pin')
PY

install -d -o root -g root -m 0700 "$build_root" "$build_root/stage"
install -d -o root -g root -m 0755 "$app_root" /opt/swe-gui/bin "$manual_root" /opt/swe-gui/materials
export DEBIAN_FRONTEND=noninteractive
/opt/swe-gui/bin/apt-build update
/opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  libqt6core6 libqt6gui6 libqt6widgets6 libqt6network6 libqt6svg6 \
  libqt6svgwidgets6 libqt6concurrent6 libqt6dbus6 zlib1g \
  libbotan-2-19 libminizip1 libpcsclite1 libusb-1.0-0 libkeyutils1 \
  libqrencode4 libxkbcommon0 libx11-6 libxi6 libxtst6 libzxcvbn0 \
  libreadline8 libopengl0 libgl1 qt6-qpa-plugins

runtime_stage="$(mktemp -d "$build_root/runtime.XXXXXXXX")"
trap 'rm -rf -- "$runtime_stage"' EXIT
tar -xzf "$archive" -C "$runtime_stage" --strip-components=3 opt/swe-gui/app
test -x "$runtime_stage/bin/keepassxc"
test -x "$runtime_stage/bin/keepassxc-cli"
cp -a "$runtime_stage/." "$app_root/"
chmod 0755 "$app_root"
# This selected binary was compiled with /opt/swe-gui/app as its prefix.
if [[ ! -e /opt/swe-gui/app && ! -L /opt/swe-gui/app ]]; then
  ln -s "$app_root" /opt/swe-gui/app
fi
[[ "$(readlink -f /opt/swe-gui/app)" == "$app_root" ]] || { echo 'Compiled prefix points elsewhere' >&2; exit 1; }
tar -xzf "$script_dir/manuals.tar.gz" -C "$manual_root"
install -m 0644 "$script_dir/assets/keepassxc-demo.kdbx" /opt/swe-gui/materials/keepassxc-demo.kdbx
install -m 0644 "$script_dir/assets/keepassxc-demo-readme.md" /opt/swe-gui/materials/keepassxc-demo-readme.md
install -m 0755 "$script_dir/launcher.sh" /opt/swe-gui/bin/keepassxc
ln -sfn "$app_root/bin/keepassxc-cli" /opt/swe-gui/bin/keepassxc-cli

version_raw="$(QT_QPA_PLATFORM=offscreen "$app_root/bin/keepassxc" --version)"
[[ "$version_raw" == *2.8.0* ]] || { echo "Unexpected KeePassXC version: $version_raw" >&2; exit 1; }
python3 - "$app_root/install-receipt.json" "$app_root/bin/keepassxc" "$version_raw" "$archive_sha" "$pin" <<'PY'
import datetime, hashlib, json, pathlib, sys
receipt_path, binary_path = map(pathlib.Path, sys.argv[1:3])
receipt = {
    'app': 'keepassxc', 'build_result': 'success',
    'source_commit': sys.argv[5], 'version': sys.argv[3],
    'runtime_archive_sha256': sys.argv[4],
    'binary_sha256': hashlib.sha256(binary_path.read_bytes()).hexdigest(),
    'installed_at_utc': datetime.datetime.now(datetime.timezone.utc).isoformat(),
    'identity_basis': 'selected passed fixed-pin build receipt and verified public runtime archive',
}
receipt_path.write_text(json.dumps(receipt, indent=2) + '\n', encoding='utf-8')
PY
rm -rf -- "$build_root/stage"
