#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/paraview
app_root=/opt/swe-gui/apps/paraview
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=81ce1f9d9830016cbf05c46831d5fba9be30e4bf538f5223aea5c7dc096583d6
source_commit=dab9405d4862f6d35958fc906e76ab47cc4db214

[[ "$(id -u)" == 0 ]] || { echo 'ParaView install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'ParaView package requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'ParaView package requires Ubuntu 22.04' >&2; exit 1; }
[[ -f "$archive" ]] || { echo "Missing fixed runtime: $archive" >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root" /opt/swe-gui/manuals/paraview

apt-get -o Dir::Etc::sourceparts=- update
DEBIAN_FRONTEND=noninteractive apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  ca-certificates libopenmpi3 openmpi-bin libtbb12 libtbbmalloc2 libqt5core5a \
  libqt5gui5 libqt5widgets5 libqt5svg5 libqt5opengl5 libqt5x11extras5 \
  libqt5help5 libqt5xml5 libqt5webkit5 libqt5printsupport5 \
  libgl1 libglu1-mesa libxt6 libhdf5-103-1 libucx0 libpython3.10 python3-numpy

stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
installed_new=false
cleanup_stage() {
  rc=$?
  if (( rc != 0 )) && [[ "$installed_new" == true ]]; then
    rm -rf -- "$app_root/runtime"
    if [[ -d "$stage/previous-runtime" ]]; then
      mv -- "$stage/previous-runtime" "$app_root/runtime"
    fi
  elif (( rc != 0 )) && [[ -d "$stage/previous-runtime" && ! -e "$app_root/runtime" ]]; then
    mv -- "$stage/previous-runtime" "$app_root/runtime"
  fi
  rm -rf -- "$stage"
}
trap cleanup_stage EXIT
tar -xzf "$archive" -C "$stage" opt/swe-gui/app
[[ -x "$stage/opt/swe-gui/app/bin/paraview" ]] || { echo 'Archived ParaView binary missing' >&2; exit 1; }
if [[ -e "$app_root/runtime" ]]; then
  [[ -d "$app_root/runtime" && ! -L "$app_root/runtime" ]] || { echo 'Unexpected runtime path' >&2; exit 1; }
  mv -- "$app_root/runtime" "$stage/previous-runtime"
fi
mv -- "$stage/opt/swe-gui/app" "$app_root/runtime"
installed_new=true
printf '%s\n' "$archive_sha" > "$build_root/runtime-archive.sha256"

# Preserve the original build path used by the archived fixed-runtime tests.
if [[ -e /opt/swe-gui/app && ! -L /opt/swe-gui/app ]]; then
  echo 'Existing /opt/swe-gui/app is not this package alias' >&2
  exit 1
fi
ln -sfn apps/paraview/runtime /opt/swe-gui/app
install -m 0755 "$script_dir/launcher.sh" "$bin_root/paraview"
install -m 0755 "$script_dir/pvpython.sh" "$bin_root/pvpython"
tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/paraview
chmod -R a+rX "$app_root/runtime" /opt/swe-gui/manuals/paraview
version_output="$(/opt/swe-gui/bin/pvpython --version 2>&1)"
[[ "$version_output" == *6.2.20260928* ]] || {
  printf 'Unexpected ParaView version: %s\n' "$version_output" >&2
  exit 1
}

python3 - "$app_root/install-receipt.json" "$archive_sha" "$source_commit" "$version_output" <<'PY'
from datetime import datetime, timezone
import json
from pathlib import Path
import sys

path = Path(sys.argv[1])
receipt = {
    "app": "paraview",
    "build_result": "success",
    "source_commit": sys.argv[3],
    "version": "6.2.20260928",
    "observed_version_output": sys.argv[4],
    "runtime_archive_sha256": sys.argv[2],
    "binary_path": "/opt/swe-gui/app/bin/paraview",
    "entrypoint": "/opt/swe-gui/bin/paraview",
    "python_entrypoint": "/opt/swe-gui/bin/pvpython",
    "execution_mode": "serial --no-mpi for convenience entrypoints; original MPI-capable binaries retained in /opt/swe-gui/app/bin",
    "installed_at_utc": datetime.now(timezone.utc).isoformat(),
    "build_identity": "historical source build from exact commit; restored public runtime archive"
}
path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
PY
chmod 0644 "$app_root/install-receipt.json"
printf 'Installed ParaView %s at %s\n' '6.2.20260928' "$source_commit"
