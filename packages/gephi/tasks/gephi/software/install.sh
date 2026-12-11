#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/gephi
apps_root=/opt/swe-gui/apps
app_root=/opt/swe-gui/apps/gephi
bin_root=/opt/swe-gui/bin
manual_root=/opt/swe-gui/manuals/gephi
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=2fd57655dc043d6dd89ffb3b88413b713cc056b970b1ef380e102bb785f07ea8
source_commit=f126e99c90a934f43087b47da4e2fb99e402faf2

[[ "$(id -u)" == 0 ]] || { echo 'Gephi install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Gephi package requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || {
  echo 'Gephi package requires Ubuntu 22.04' >&2; exit 1;
}
[[ -f "$archive" ]] || { echo 'Frozen runtime archive is missing' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$bin_root"
if [[ -e "$app_root" ]]; then
  python3 - "$app_root/install-receipt.json" "$source_commit" "$archive_sha" \
    "$app_root/bin/gephi" "$bin_root/gephi" <<'PY'
import hashlib
import json
from pathlib import Path
import sys

receipt = Path(sys.argv[1])
try:
    record = json.loads(receipt.read_text(encoding="utf-8"))
except (OSError, ValueError):
    raise SystemExit("Existing Gephi installation lacks a valid receipt")
if (record.get("app") != "gephi" or record.get("build_result") != "success"
        or record.get("source_commit") != sys.argv[2]
        or record.get("runtime_archive_sha256") != sys.argv[3]):
    raise SystemExit("Existing Gephi installation has a different build identity")
for path, field in ((Path(sys.argv[4]), "binary_sha256"),
                    (Path(sys.argv[5]), "launcher_sha256")):
    try:
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
    except OSError:
        raise SystemExit(f"Existing Gephi installation is missing {path}")
    if digest != record.get(field):
        raise SystemExit(f"Existing Gephi installation has modified {path}")
PY
  [[ -x "$app_root/bin/gephi" && -x "$bin_root/gephi" ]] || {
    echo 'Existing Gephi installation is incomplete' >&2; exit 1;
  }
  [[ -r "$manual_root/README.md" && -r "$manual_root/provenance.json" \
    && -r "$manual_root/QUICKSTART.md" ]] || {
    echo 'Existing Gephi manual installation is incomplete' >&2; exit 1;
  }
  exit 0
fi

export DEBIAN_FRONTEND=noninteractive
apt-get -o Dir::Etc::sourceparts=- update
apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  ca-certificates openjdk-17-jre libgl1 libgl1-mesa-dri libx11-6 libxext6 \
  libxtst6 libxi6 libxrandr2 libxrender1 libfontconfig1 libfreetype6 \
  xfonts-scalable

stage=''
app_stage=''
cleanup() {
  [[ -z "$stage" ]] || rm -rf -- "$stage"
  [[ -z "$app_stage" ]] || rm -rf -- "$app_stage"
}
trap cleanup EXIT
stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
tar -xzf "$archive" -C "$stage"
[[ -x "$stage/opt/swe-gui/app/bin/gephi" ]] || {
  echo 'Frozen runtime has no Gephi launcher' >&2; exit 1;
}
install -d -o root -g root -m 0755 "$apps_root"
app_stage="$(mktemp -d "$apps_root/.gephi-install.XXXXXXXX")"
cp -a "$stage/opt/swe-gui/app/." "$app_stage/"
chmod -R a+rX "$app_stage"
[[ -x "$app_stage/bin/gephi" ]] || {
  echo 'Staged Gephi launcher is incomplete' >&2; exit 1;
}
install -m 0755 "$script_dir/launcher.sh" "$bin_root/gephi"
install -d -o root -g root -m 0755 "$manual_root"
tar --no-same-owner --no-same-permissions -xzf "$script_dir/manuals.tar.gz" -C "$manual_root"
chmod -R a+rX "$manual_root"

python3 - "$app_stage/install-receipt.json" "$source_commit" "$archive_sha" \
  "$app_stage/bin/gephi" "$bin_root/gephi" "$app_root/bin/gephi" <<'PY'
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import sys

receipt, commit, archive_sha, binary, launcher, final_binary = sys.argv[1:]
binary = Path(binary)
launcher = Path(launcher)
record = {
    "app": "gephi",
    "build_result": "success",
    "source_commit": commit,
    "version": "0.11.3-SNAPSHOT",
    "runtime_archive_sha256": archive_sha,
    "binary_path": final_binary,
    "binary_sha256": hashlib.sha256(binary.read_bytes()).hexdigest(),
    "launcher_path": str(launcher),
    "launcher_sha256": hashlib.sha256(launcher.read_bytes()).hexdigest(),
    "installed_at_utc": datetime.now(timezone.utc).isoformat(),
    "build_identity": "app.json + assets/selected-build-identity.json",
}
Path(receipt).write_text(json.dumps(record, indent=2) + "\n", encoding="utf-8")
Path(receipt).chmod(0o644)
PY
mv -T -- "$app_stage" "$app_root"
app_stage=''
