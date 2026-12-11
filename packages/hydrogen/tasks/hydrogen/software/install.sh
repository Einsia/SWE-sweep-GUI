#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/hydrogen
build_root=/var/lib/swe-gui/build/hydrogen
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/runtime-bundle.tar.gz"
archive_sha=b08ef897892ca09b94dfa800edbd0a390c79b8460840313ef345f92765b0bdb6
binary_sha=c3ceb84061efa94f2210734a50f6d02ae4b00a06fad86f8697fdd02b131c1e77
pin=2c4a951f1aafc91134719b12b7772a4e373cd444

[[ "$(id -u)" == 0 ]] || { echo 'Hydrogen install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Hydrogen runtime requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Hydrogen runtime requires Ubuntu 22.04' >&2; exit 1; }
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
  liblo7 libqt5xml5 libqt5test5
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

# The archive was produced by the fixed source build and carries its libraries,
# drumkits, demo songs and Qt runtime assets as installed under /opt/swe-gui/app.
if [[ ! -x "$app_root/bin/hydrogen" ]] || ! printf '%s  %s\n' "$binary_sha" "$app_root/bin/hydrogen" | sha256sum --status --check -; then
  stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
  trap 'rm -rf -- "$stage"' EXIT
  tar -xzf "$archive" -C "$stage" --no-same-owner
  [[ -x "$stage/opt/swe-gui/app/bin/hydrogen" ]] || { echo 'archive lacks Hydrogen binary' >&2; exit 1; }
  printf '%s  %s\n' "$binary_sha" "$stage/opt/swe-gui/app/bin/hydrogen" | sha256sum --status --check -
  cp -a "$stage/opt/swe-gui/app/." "$app_root/"
  chmod -R a+rX "$app_root"
fi

# The runtime does not need installed implementation headers. Keep them in
# root-private storage on both extraction and matching-binary paths.
if [[ -d "$app_root/include" ]]; then
  chown -R root:root "$app_root/include"
  chmod -R go-rwx "$app_root/include"
  chmod 0700 "$app_root/include"
fi

# The frozen binary resolves bundled drumkits and demos under its build prefix.
if [[ -e /opt/swe-gui/app || -L /opt/swe-gui/app ]]; then
  [[ "$(readlink -f /opt/swe-gui/app)" == "$app_root" ]] || {
    echo 'frozen Hydrogen prefix is occupied by another installation' >&2
    exit 1
  }
else
  ln -s "$app_root" /opt/swe-gui/app
fi

install -m 0755 "$script_dir/launcher.sh" "$bin_root/hydrogen"
printf '%s  %s\n' "$binary_sha" "$app_root/bin/hydrogen" | sha256sum --status --check -
if LD_LIBRARY_PATH="$app_root/lib:$app_root/lib/x86_64-linux-gnu:$app_root/lib64" \
    ldd "$app_root/bin/hydrogen" | grep -q 'not found'; then
  echo 'Hydrogen runtime has unresolved shared libraries' >&2
  exit 1
fi
tar -tzf "$script_dir/manuals.tar.gz" | grep -Fxq workflow.md
install -d -m 0755 "$app_root/manuals"
tar -xzf "$script_dir/manuals.tar.gz" -C "$app_root/manuals" --no-same-owner
chmod -R a+rX "$app_root/manuals"

python3 - "$app_root/install-receipt.json" "$app_root/bin/hydrogen" "$bin_root/hydrogen" <<'PY'
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import sys

receipt, binary, launcher = map(Path, sys.argv[1:])
def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()
value = {
    "app": "hydrogen", "status": "installed", "build_result": "success",
    "source_commit": "2c4a951f1aafc91134719b12b7772a4e373cd444",
    "version": "2.0.0-pre-alpha", "build_identity": "bundled build",
    "runtime_archive_sha256": "b08ef897892ca09b94dfa800edbd0a390c79b8460840313ef345f92765b0bdb6",
    "binary_sha256": digest(binary), "launcher_sha256": digest(launcher),
    "installed_at_utc": datetime.now(timezone.utc).isoformat()
}
receipt.write_text(json.dumps(value, indent=2) + "\n")
receipt.chmod(0o644)
PY
