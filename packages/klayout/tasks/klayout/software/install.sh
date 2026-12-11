#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/klayout
app_root=/opt/swe-gui/apps/klayout
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/runtime.tar.gz"
pin=ddb72b41085d8cd203d9a21e8c08f4828e309e8e
archive_sha=3bd7895d9fe70c5820c94a9c9ee351c120b3313776041adf07019286f7a52802
binary_sha=7d19dfa8efa1918fa16c3f942ef9e97d7c27491225649a2f3419d18d26a82e59

[[ "$(id -u)" == 0 ]] || { echo 'KLayout install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'KLayout requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'KLayout requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
tar -xzf "$archive" -C "$stage"
test -x "$stage/opt/swe-gui/app/bin/klayout"
printf '%s  %s\n' "$binary_sha" "$stage/opt/swe-gui/app/bin/klayout" | sha256sum --status --check -

DEBIAN_FRONTEND=noninteractive apt-get -o Dir::Etc::sourceparts=- update
DEBIAN_FRONTEND=noninteractive apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  libqt5core5a libqt5gui5 libqt5widgets5 libqt5svg5 libqt5multimedia5 \
  libqt5multimediawidgets5 \
  libqt5xmlpatterns5 libqt5opengl5 libqt5printsupport5 libqt5network5 \
  libqt5sql5 libqt5designer5 libruby3.0 libpython3.10 \
  libexpat1 libcurl4 libgit2-1.1 libgl1 zlib1g libx11-6 libxcb1 python3

install -d -o root -g root -m 0755 "$app_root/runtime"
cp -a "$stage/opt/swe-gui/app/." "$app_root/runtime/"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/klayout"
install -d -o root -g root -m 0755 /opt/swe-gui/manuals/klayout
tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/klayout

LD_LIBRARY_PATH="$app_root/runtime/bin${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
  "$app_root/runtime/bin/klayout" -v > "$build_root/version.txt" 2>&1
python3 - "$app_root/install-receipt.json" "$build_root/version.txt" <<'PY'
import hashlib
import json
from datetime import datetime, timezone
from pathlib import Path
import sys

receipt = Path(sys.argv[1])
version_output = Path(sys.argv[2]).read_text(encoding="utf-8", errors="replace").strip()
binary = Path("/opt/swe-gui/apps/klayout/runtime/bin/klayout")
binary_sha = hashlib.sha256(binary.read_bytes()).hexdigest()
expected = "7d19dfa8efa1918fa16c3f942ef9e97d7c27491225649a2f3419d18d26a82e59"
if binary_sha != expected:
    raise SystemExit("installed KLayout binary hash differs from fixed build")
receipt.write_text(json.dumps({
    "app": "klayout", "build_result": "success",
    "source_commit": "ddb72b41085d8cd203d9a21e8c08f4828e309e8e",
    "version": version_output, "binary_sha256": binary_sha,
    "runtime_archive_sha256": "3bd7895d9fe70c5820c94a9c9ee351c120b3313776041adf07019286f7a52802",
    "installed_at_utc": datetime.now(timezone.utc).isoformat(),
}, indent=2) + "\n", encoding="utf-8")
receipt.chmod(0o644)
PY
