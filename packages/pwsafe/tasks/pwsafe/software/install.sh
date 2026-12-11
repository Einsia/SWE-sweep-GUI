#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/pwsafe
bin_root=/opt/swe-gui/bin
build_root=/var/lib/swe-gui/build/pwsafe
materials_root=/opt/swe-gui/materials
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=fed03f48b21c47bb5e9c4bace12e465ff5b701cf4428e4630864c68a6c28487d
binary_sha=2bc18e17410b31884e9821811efda49fcfcc2eb234048318167597bd04ce7886
source_commit=34a97872cf0eececf65d2c757989cb6d97950d8d

[[ "$(id -u)" == 0 ]] || { echo 'Password Safe install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Requires Ubuntu 22.04' >&2; exit 1; }

printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root" "$materials_root" /opt/swe-gui/manuals/pwsafe

# The frozen binary was built from the assigned source commit in the accepted
# historical build. Its archive and installed executable are both checked.
apt-get -o Dir::Etc::sourceparts=- update -qq
DEBIAN_FRONTEND=noninteractive apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  libwxgtk3.0-gtk3-0v5 libxerces-c3.2 libqrencode4 libmagic1 libxtst6 \
  libcurl4 libssl3 libx11-6
stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
trap 'find "$stage" -depth -delete' EXIT
tar -xzf "$archive" -C "$stage"
[[ -x "$stage/opt/swe-gui/app/bin/pwsafe" && -x "$stage/opt/swe-gui/app/bin/pwsafe-cli" ]]
printf '%s  %s\n' "$binary_sha" "$stage/opt/swe-gui/app/bin/pwsafe" | sha256sum --status --check -
cp -a "$stage/opt/swe-gui/app/." "$app_root/"
printf '%s  %s\n' "$binary_sha" "$app_root/bin/pwsafe" | sha256sum --status --check -

tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/pwsafe
[[ -f /opt/swe-gui/manuals/pwsafe/README.md && -f /opt/swe-gui/manuals/pwsafe/provenance.json ]]
[[ -f /opt/swe-gui/manuals/pwsafe/upstream/help/default_wx/html/Welcome.html ]]
find /opt/swe-gui/manuals/pwsafe -type d -exec chmod 0755 {} +
find /opt/swe-gui/manuals/pwsafe -type f -exec chmod 0644 {} +

# Public, synthetic input only. The sample passphrase is documented in the
# task prompt; no user credential or historical author evidence is installed.
sample="$materials_root/swe-sweep-gui-sample.psafe3"
if [[ ! -s "$sample" ]]; then
  "$app_root/bin/pwsafe-cli" "$sample" --create --passphrase='SWESweepGUI-Example-Only-2026'
  "$app_root/bin/pwsafe-cli" "$sample" \
    --add='Title=SWESweepGUI Demo,Username=sample-user,Password=example-only' \
    --passphrase='SWESweepGUI-Example-Only-2026'
fi
sample_entry=$("$app_root/bin/pwsafe-cli" "$sample" --search='SWESweepGUI Demo' \
  --print=Title,Username --passphrase='SWESweepGUI-Example-Only-2026')
[[ "$sample_entry" == *"Title: SWESweepGUI Demo"* && "$sample_entry" == *"Username: sample-user"* ]] || {
  echo 'Synthetic sample entry verification failed' >&2
  exit 1
}
chown qa:qa "$sample"
chmod 0600 "$sample"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/pwsafe"
python3 - "$app_root/install-receipt.json" "$source_commit" "$archive_sha" "$binary_sha" <<'PY'
import datetime
import json
from pathlib import Path
import sys

path = Path(sys.argv[1])
receipt = {
    "app": "pwsafe", "build_result": "success", "status": "installed",
    "source_commit": sys.argv[2], "version": "PasswordSafe v1.25",
    "runtime_archive_sha256": sys.argv[3], "binary_sha256": sys.argv[4],
    "build_identity": "accepted historical bundled build",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "binary_path": "/opt/swe-gui/apps/pwsafe/bin/pwsafe",
}
path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
PY
chmod 0644 "$app_root/install-receipt.json"
