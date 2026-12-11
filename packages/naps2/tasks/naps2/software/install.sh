#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=259c1a0f464b36d5b4a06373d0806c49b1519f9c0b21a6c09ff992abecbcc3e3
binary_sha=a716d1b951f2f42456d65312b9e0d92d111f2365ae8de52fa54c1e3d629b06ed
commit=8acc63c4f349fa9d3a14e5a360bd27c736ceabdf
private_root=/var/lib/swe-gui/build/naps2
app_root=/opt/swe-gui/apps/naps2
bin_root=/opt/swe-gui/bin

die() { printf 'NAPS2 install: %s\n' "$*" >&2; exit 1; }
[[ "$(id -u)" == 0 ]] || die 'run as root'
[[ "$(uname -m)" == x86_64 ]] || die 'requires x86_64 Ubuntu'
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || die 'requires Ubuntu 22.04'
[[ -f "$archive" ]] || die "missing frozen runtime: $archive"
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check - || die 'runtime archive hash mismatch'

install -d -o root -g root -m 0700 "$private_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
if [[ -d "$app_root/runtime" ]]; then
  [[ -f "$app_root/install-receipt.json" ]] || die 'existing runtime has no identity receipt'
  printf '%s  %s\n' "$binary_sha" "$app_root/runtime/naps2" | sha256sum --status --check - \
    || die 'existing runtime differs from fixed executable'
  python3 - "$app_root/install-receipt.json" "$commit" <<'PY'
import json
import sys
with open(sys.argv[1], encoding="utf-8") as file:
    receipt = json.load(file)
if receipt.get("source_commit") != sys.argv[2] or receipt.get("build_result") != "success":
    raise SystemExit("existing install receipt does not match the fixed build")
PY
  install -m 0755 "$script_dir/launcher.sh" "$bin_root/naps2"
  exit 0
fi

apt_ubuntu() {
  apt-get -o Dir::Etc::sourcelist=/etc/apt/sources.list -o Dir::Etc::sourceparts=- "$@"
}
apt_ubuntu update -qq
DEBIAN_FRONTEND=noninteractive apt_ubuntu install -y --no-install-recommends \
  ca-certificates libgtk-3-0 libgdiplus libsane1 libnss3 libicu70 \
  libfontconfig1 tesseract-ocr-eng python3-pil

work="$(mktemp -d "$private_root/stage.XXXXXXXX")"
tar -xzf "$archive" -C "$work" --no-same-owner
runtime="$work/opt/swe-gui/app"
[[ -x "$runtime/naps2" ]] || die 'archive has no NAPS2 executable'
printf '%s  %s\n' "$binary_sha" "$runtime/naps2" | sha256sum --status --check - \
  || die 'frozen runtime executable hash mismatch'
mv "$runtime" "$app_root/runtime"
chmod -R a+rX "$app_root/runtime"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/naps2"

python3 - "$app_root/install-receipt.json" "$commit" "$archive_sha" "$binary_sha" <<'PY'
from datetime import datetime, timezone
import json
from pathlib import Path
import sys

receipt = {
    "app": "naps2",
    "status": "installed",
    "build_result": "success",
    "source_commit": sys.argv[2],
    "version": "8.5.1+" + sys.argv[2],
    "version_evidence": "pinned build CLI --help",
    "runtime_archive_sha256": sys.argv[3],
    "binary_path": "/opt/swe-gui/apps/naps2/runtime/naps2",
    "binary_sha256": sys.argv[4],
    "entrypoint": "/opt/swe-gui/bin/naps2",
    "installed_at_utc": datetime.now(timezone.utc).isoformat(),
}
Path(sys.argv[1]).write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
PY
chmod 0644 "$app_root/install-receipt.json"
rmdir "$work/opt/swe-gui/apps" "$work/opt/swe-gui/bin" \
  "$work/opt/swe-gui" "$work/opt" "$work"
printf '%s\n' 'NAPS2 fixed runtime installed; GUI and workflow checks remain separate.'
