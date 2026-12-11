#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
private_root=/var/lib/swe-gui/build/pulseview
app_root=/opt/swe-gui/apps/pulseview
bin_root=/opt/swe-gui/bin
manual_root=/opt/swe-gui/manuals/pulseview
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=459084ced5ba58df249f3055ddc4444be734965a183e93b9766e95cc513bb23c
binary_sha=df5bb40a530b1dcc6b6d2e595b6a922dea8cdb5b38d9741e6d1fbcc8c001cd55
source_commit=9e5ccb72d09fe70cda63445aaf3957568567abf5

fail() { printf 'PulseView install: %s\n' "$*" >&2; exit 1; }
[[ "$(id -u)" == 0 ]] || fail 'run as root'
[[ "$(uname -m)" == x86_64 ]] || fail 'requires x86_64'
# shellcheck disable=SC1091
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || fail 'requires Ubuntu 22.04'
[[ -f "$archive" ]] || fail 'missing fixed-runtime archive'
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check - || fail 'archive hash mismatch'

apt_build=/opt/swe-gui/bin/apt-build
[[ -x "$apt_build" ]] || fail 'missing guest apt-build wrapper'
"$apt_build" update
"$apt_build" install -y \
  --allow-downgrades --no-install-recommends \
  'libsigrokcxx4=0.5.2-3build1' 'libsigrok4=0.5.2-3build1' \
  'libsigrokdecode4=0.5.3-2ubuntu1' \
  'libqt5widgets5=5.15.3+dfsg-2ubuntu0.2' 'libqt5svg5=5.15.3-1' \
  'libglibmm-2.4-1v5=2.66.2-2' \
  'libboost-filesystem1.74.0=1.74.0-14ubuntu3' \
  'libboost-serialization1.74.0=1.74.0-14ubuntu3' \
  'libboost-system1.74.0=1.74.0-14ubuntu3' 'libgl1=1.4.0-1'

# Require the fixed library versions so the guest uses the intended
# dependency build.
for spec in \
  'libsigrok4:amd64=0.5.2-3build1' \
  'libsigrokcxx4:amd64=0.5.2-3build1' \
  'libsigrokdecode4:amd64=0.5.3-2ubuntu1' \
  'libqt5widgets5:amd64=5.15.3+dfsg-2ubuntu0.2' \
  'libqt5svg5:amd64=5.15.3-1' \
  'libglibmm-2.4-1v5:amd64=2.66.2-2' \
  'libboost-filesystem1.74.0:amd64=1.74.0-14ubuntu3' \
  'libboost-serialization1.74.0:amd64=1.74.0-14ubuntu3' \
  'libboost-system1.74.0:amd64=1.74.0-14ubuntu3' \
  'libgl1:amd64=1.4.0-1'; do
  package="${spec%%=*}"
  expected="${spec#*=}"
  actual="$(dpkg-query -W -f='${Version}' "$package")"
  [[ "$actual" == "$expected" ]] || fail "$package version $actual differs from $expected"
done

install -d -o root -g root -m 0700 "$private_root"
work="$(mktemp -d "$private_root/stage.XXXXXXXX")"
cleanup_stage() {
  if [[ -d "$work" ]]; then
    rm -rf -- "$work"
  fi
}
trap cleanup_stage EXIT
tar -xzf "$archive" -C "$work"
[[ -x "$work/opt/swe-gui/app/bin/pulseview" ]] || fail 'archive has no PulseView executable'
printf '%s  %s\n' "$binary_sha" "$work/opt/swe-gui/app/bin/pulseview" | sha256sum --status --check - \
  || fail 'executable differs from audited fixed build'

install -d -m 0755 "$app_root" "$bin_root" "$manual_root" /opt/swe-gui/materials/pulseview
cp -a "$work/opt/swe-gui/app/." "$app_root/"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/pulseview"
install -m 0644 "$script_dir/assets/sample.vcd" /opt/swe-gui/materials/pulseview/sample.vcd
tar -xzf "$script_dir/manuals.tar.gz" -C "$manual_root"
chmod -R a+rX "$app_root" "$manual_root"
ldd "$app_root/bin/pulseview" > "$private_root/ldd.txt"
if grep -q 'not found' "$private_root/ldd.txt"; then fail 'unresolved shared library'; fi
printf '%s  %s\n' "$binary_sha" "$app_root/bin/pulseview" | sha256sum --status --check - \
  || fail 'installed executable hash mismatch'
version_output="$(QT_QPA_PLATFORM=offscreen "$app_root/bin/pulseview" -D --version)" \
  || fail 'installed executable version check failed'
version_line="${version_output%%$'\n'*}"
[[ "$version_line" == 'PulseView 0.5.0-git-9e5ccb7' ]] || fail "unexpected installed executable version: $version_line"

python3 - "$app_root/install-receipt.json" "$source_commit" "$archive_sha" "$binary_sha" "$version_line" <<'PY'
import datetime
import hashlib
import json
from pathlib import Path
import subprocess
import sys

path = Path(sys.argv[1])
binary = Path("/opt/swe-gui/apps/pulseview/bin/pulseview")
actual_binary_sha = hashlib.sha256(binary.read_bytes()).hexdigest()
if actual_binary_sha != sys.argv[4]:
    raise SystemExit("installed executable hash changed before receipt")
dependencies = {}
for package in (
    "libsigrok4:amd64", "libsigrokcxx4:amd64", "libsigrokdecode4:amd64",
    "libqt5widgets5:amd64", "libqt5svg5:amd64", "libglibmm-2.4-1v5:amd64",
    "libboost-filesystem1.74.0:amd64", "libboost-serialization1.74.0:amd64",
    "libboost-system1.74.0:amd64", "libgl1:amd64",
):
    dependencies[package] = subprocess.check_output(
        ["dpkg-query", "-W", "-f=${Version}", package], text=True
    ).strip()
receipt = {
    "app": "pulseview",
    "status": "installed",
    "build_result": "success",
    "source_commit": sys.argv[2],
    "version": sys.argv[5].removeprefix("PulseView "),
    "version_output": sys.argv[5],
    "runtime_archive_sha256": sys.argv[3],
    "binary_sha256": actual_binary_sha,
    "dependency_versions": dependencies,
    "binary_path": "/opt/swe-gui/apps/pulseview/bin/pulseview",
    "launcher_path": "/opt/swe-gui/bin/pulseview",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "build_identity": "selected public runtime archive from bundled build",
}
path.write_text(json.dumps(receipt, indent=2) + "\n")
path.chmod(0o644)
PY
