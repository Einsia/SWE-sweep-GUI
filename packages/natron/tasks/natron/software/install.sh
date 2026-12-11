#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/natron
app_root=/opt/swe-gui/apps/natron
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/runtime-bundle.tar.gz"
archive_sha=5ca981f802a0a6d538239a28f37d2c09c84f987fae2ba25dc7f5f8bc9e3a815a
binary_sha=c99a64d5e7470646b28de2f948f8f6100444279c2607473fe9ab3676bc2624dd
source_commit=f605382aa1daa41af761fadbbdb68f9b65ad9554

die() { printf 'Natron install: %s\n' "$*" >&2; exit 1; }
[[ "$(id -u)" == 0 ]] || die 'root required'
[[ "$(uname -m)" == x86_64 ]] || die 'x86_64 required'
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || die 'Ubuntu 22.04 required'
[[ -f "$archive" ]] || die 'fixed runtime bundle missing'
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check - \
  || die 'fixed runtime bundle hash mismatch'

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"

# The archived executable was built from the assigned clean source tree; the
# archive and executable hashes identify the fixed runtime.
ubuntu_sources="$build_root/ubuntu.sources.list"
[[ -r /usr/share/keyrings/ubuntu-archive-keyring.gpg ]] \
  || die 'Ubuntu archive keyring missing'
cat > "$ubuntu_sources" <<'APT'
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy-updates main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://security.ubuntu.com/ubuntu/ jammy-security main restricted universe multiverse
APT
apt_ubuntu() { apt-get -o "Dir::Etc::sourcelist=$ubuntu_sources" -o Dir::Etc::sourceparts=- "$@"; }
apt_ubuntu update -qq
DEBIAN_FRONTEND=noninteractive apt_ubuntu install -y --no-install-recommends \
  libqt5widgets5 libqt5opengl5 libqt5xml5 libqt5svg5 libqt5network5 \
  libqt5gui5 libqt5core5a libqt5concurrent5 libpython3.10 \
  libboost-serialization1.74.0 libglew2.2 \
  libglu1-mesa libfontconfig1 libxrandr2 libxi6 libxcursor1 \
  python3-pyside2.qtcore python3-pyside2.qtgui python3-pyside2.qtwidgets

if [[ ! -x "$app_root/bin/Natron" ]]; then
  stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
  tar -xzf "$archive" -C "$stage"
  [[ -x "$stage/opt/swe-gui/app/bin/Natron" ]] || die 'archive executable missing'
  printf '%s  %s\n' "$binary_sha" "$stage/opt/swe-gui/app/bin/Natron" \
    | sha256sum --status --check - || die 'archive executable hash mismatch'
  cp -a "$stage/opt/swe-gui/app/." "$app_root/"
  rm -rf -- "$stage"
fi

printf '%s  %s\n' "$binary_sha" "$app_root/bin/Natron" \
  | sha256sum --status --check - || die 'installed executable hash mismatch'
install -m 0644 "$script_dir/assets/raw.ocio" "$app_root/share/raw.ocio"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/natron"
ldd "$app_root/bin/Natron" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  die "runtime dependency missing; see $build_root/ldd.txt"
fi
for plugin in Merge Roto; do
  plugin_binary="$app_root/Plugins/OFX/$plugin.ofx.bundle/Contents/Linux-x86-64/$plugin.ofx"
  [[ -f "$plugin_binary" ]] || die "$plugin OFX binary missing"
  LD_LIBRARY_PATH="$app_root/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
    ldd "$plugin_binary" > "$build_root/$plugin.ofx-ldd.txt"
  if grep -q 'not found' "$build_root/$plugin.ofx-ldd.txt"; then
    die "$plugin OFX dependency missing; see $build_root/$plugin.ofx-ldd.txt"
  fi
done

LD_LIBRARY_PATH="$app_root/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
  "$app_root/bin/Natron" --version > "$build_root/version.txt" 2>&1 \
  || die "version probe failed; see $build_root/version.txt"
python3 - "$app_root/install-receipt.json" "$build_root/version.txt" <<'PY'
import json
from datetime import datetime, timezone
from pathlib import Path
import sys

receipt, version_file = map(Path, sys.argv[1:])
version_text = version_file.read_text(encoding="utf-8", errors="replace").strip()
if "Natron" not in version_text:
    raise SystemExit("version output does not identify Natron")
data = {
    "app": "natron", "build_result": "success",
    "source_commit": "f605382aa1daa41af761fadbbdb68f9b65ad9554",
    "version": version_text,
    "binary_path": "/opt/swe-gui/apps/natron/bin/Natron",
    "binary_sha256": "c99a64d5e7470646b28de2f948f8f6100444279c2607473fe9ab3676bc2624dd",
    "runtime_archive_sha256": "5ca981f802a0a6d538239a28f37d2c09c84f987fae2ba25dc7f5f8bc9e3a815a",
    "original_build_receipt_sha256": "6ad456da736cb4a6140f601d3d2e99821e15df843b388e40e5269eeff5b544b9",
    "build_origin": "archived fixed-source build",
    "installed_at": datetime.now(timezone.utc).isoformat(),
    "identity_limit": "Embedded version commit text differs from selected source pin; see QA environment record."
}
receipt.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
receipt.chmod(0o644)
PY
printf 'Installed Natron from fixed-source archived build %s\n' "$source_commit"
