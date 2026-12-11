#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=c3ea3d14da078d4cf582da4436369cd181b16f2f4b078770c89e22f44b097691
binary_sha=53df9f994213bf036ed60d53c1a3ec9bdb3bb33ec6ca016266fabd927bd359fd
pin=4c1191ac442e1bcceb60d7c2497e0baf5d5f4fa9
build_root=/var/lib/swe-gui/build/geany
app_root=/opt/swe-gui/apps/geany
bin_root=/opt/swe-gui/bin

[[ "$(id -u)" == 0 ]] || { echo 'Geany install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Geany runtime requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Geany runtime requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

apt-get -o Dir::Etc::sourcelist=/etc/apt/sources.list -o Dir::Etc::sourceparts=- update -qq
DEBIAN_FRONTEND=noninteractive apt-get -o Dir::Etc::sourcelist=/etc/apt/sources.list \
  -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  libgtk-3-0 libvte-2.91-0 libxml2 libenchant-2-2

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 /opt/swe-gui/apps "$bin_root"
if [[ ! -d "$app_root" ]]; then
  work="$(mktemp -d "$build_root/extract.XXXXXXXX")"
  python3 - "$archive" "$work" <<'PY'
import pathlib
import sys
import tarfile

archive, destination = map(pathlib.Path, sys.argv[1:])
with tarfile.open(archive, "r:gz") as bundle:
    members = bundle.getmembers()
    for member in members:
        path = pathlib.PurePosixPath(member.name)
        if path.is_absolute() or ".." in path.parts or path.parts[:3] != ("opt", "swe-gui", "app"):
            if member.isdir() and member.name.rstrip("/") in {"opt", "opt/swe-gui", "opt/swe-gui/apps", "opt/swe-gui/bin"}:
                continue
            raise SystemExit(f"unexpected runtime archive member: {member.name}")
        if member.issym() and not (member.name.endswith("/libgeany.so") and member.linkname == "libgeany.so.0"):
            raise SystemExit(f"unexpected runtime archive link: {member.name}")
        if not (member.isfile() or member.isdir() or member.issym()):
            raise SystemExit(f"unexpected runtime archive type: {member.name}")
    bundle.extractall(destination, members=members)
PY
  mv -- "$work/opt/swe-gui/app" "$app_root"
  rmdir "$work/opt/swe-gui/apps" "$work/opt/swe-gui/bin" "$work/opt/swe-gui" "$work/opt" "$work"
fi

[[ -x "$app_root/bin/geany" ]] || { echo 'Geany binary missing' >&2; exit 1; }
printf '%s  %s\n' "$binary_sha" "$app_root/bin/geany" | sha256sum --status --check -
if [[ -e /opt/swe-gui/app || -L /opt/swe-gui/app ]]; then
  [[ "$(readlink -f /opt/swe-gui/app)" == "$app_root" ]] || { echo 'Conflicting Geany compiled prefix' >&2; exit 1; }
else
  ln -s "$app_root" /opt/swe-gui/app
fi
install -m 0755 "$script_dir/launcher.sh" "$bin_root/geany"

python3 - "$app_root/install-receipt.json" "$app_root/bin/geany" "$bin_root/geany" "$pin" "$archive_sha" <<'PY'
import datetime
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys

receipt, binary, launcher = map(Path, sys.argv[1:4])
pin, archive_sha = sys.argv[4:6]
env = os.environ.copy()
library_dir = str(binary.parent.parent / "lib/x86_64-linux-gnu")
env["LD_LIBRARY_PATH"] = library_dir + (":" + env["LD_LIBRARY_PATH"] if env.get("LD_LIBRARY_PATH") else "")
version_check = subprocess.run([str(binary), "--version"], env=env,
    capture_output=True, text=True, timeout=15, check=True)
version = next((line.strip() for line in version_check.stdout.splitlines()
    if re.match(r"(?i)^geany 2\.1(?:\b|$)", line.strip())), None)
if version is None:
    raise SystemExit("installed Geany binary did not report version 2.1")
record = {
    "app": "geany", "build_result": "success", "source_commit": pin,
    "version": version, "version_command": "bin/geany --version",
    "runtime_archive_sha256": archive_sha,
    "binary_sha256": hashlib.sha256(binary.read_bytes()).hexdigest(),
    "launcher_sha256": hashlib.sha256(launcher.read_bytes()).hexdigest(),
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "provenance": "confirmed selected build bundled build"
}
receipt.write_text(json.dumps(record, indent=2) + "\n", encoding="utf-8")
receipt.chmod(0o644)
PY
