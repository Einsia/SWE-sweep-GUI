#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

app=openmodelica
source_commit=85dbf75b79c578479f423867cfe6836a5848b5f7
archive_sha=58c662a706d674a51caca411dc3ca33b8758c6edfe1c1472bf5dcce65958f4c3
static_archive_sha=44e14b3c5e6545763082fad6c2603b0035c21714af034d197c5ff56bc6fd4485
msl_archive_sha=ef559076d9cb9925825e29778e1e29e7b19c9c53da467c6c5c32d251ae096461
app_root=/opt/swe-gui/apps/openmodelica
runtime_root="$app_root/runtime"
build_root=/var/lib/swe-gui/build/openmodelica
bin_root=/opt/swe-gui/bin
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
archive="$script_dir/assets/runtime-bundle.tar.gz"
static_archive="$script_dir/assets/runtime-static-libs.tar.gz"
msl_archive="$script_dir/assets/msl-public-4.0.0-4.1.0.tar.gz"
msl_root=/home/qa/.openmodelica/libraries

fail() { printf 'OpenModelica install: %s\n' "$*" >&2; exit 1; }
[[ "$(id -u)" == 0 ]] || fail 'root is required'
[[ "$(uname -m)" == x86_64 ]] || fail 'requires x86_64'
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || fail 'requires Ubuntu 22.04'
[[ -f "$archive" ]] || fail "missing frozen runtime archive: $archive"
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --check --status - || fail 'frozen runtime archive differs from the recorded build'
[[ -f "$static_archive" ]] || fail "missing same-build static libraries: $static_archive"
printf '%s  %s\n' "$static_archive_sha" "$static_archive" | sha256sum --check --status - || fail 'same-build static libraries differ from the recorded asset'
[[ -f "$msl_archive" ]] || fail "missing public Modelica libraries: $msl_archive"
printf '%s  %s\n' "$msl_archive_sha" "$msl_archive" | sha256sum --check --status - || fail 'public Modelica library archive differs from the recorded asset'

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
if [[ -e /opt/swe-gui/app && ! -L /opt/swe-gui/app ]]; then
  fail 'original OpenModelica prefix is occupied by another installation'
fi
if [[ -L /opt/swe-gui/app && "$(readlink -f /opt/swe-gui/app)" != "$runtime_root" ]]; then
  fail 'original OpenModelica prefix points to another installation'
fi

export DEBIAN_FRONTEND=noninteractive
apt-get -o Dir::Etc::sourceparts=- update
apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  build-essential cmake ninja-build pkg-config gcc g++ gfortran make \
  libqt5svg5 libqt5webkit5 libqt5opengl5 libqt5xml5 libopenscenegraph161 \
  libomniorb4-2 libcurl4 libreadline8 libncurses6 liblapack3 libopenblas0-pthread \
  libhdf5-103-1 libexpat1 libhwloc15 libboost-program-options1.74.0 \
  libboost-filesystem1.74.0 libboost-serialization1.74.0 \
  libboost-graph1.74.0 libboost-chrono1.74.0 libuuid1 \
  libboost-program-options-dev libboost-filesystem-dev \
  libboost-serialization-dev libboost-graph-dev libboost-chrono-dev \
  libboost-system-dev libboost-thread-dev \
  libzmq5 libxml2 libsqlite3-0 zlib1g-dev

if [[ ! -x "$runtime_root/bin/OMEdit" || ! -x "$runtime_root/bin/omc" ]]; then
  install -d -m 0755 "$runtime_root"
  tar -xzf "$archive" --strip-components=3 -C "$runtime_root" --no-same-owner
fi
[[ -x "$runtime_root/bin/OMEdit" && -x "$runtime_root/bin/omc" ]] || fail 'frozen archive lacks OMEdit or omc'
tar -xzf "$static_archive" --strip-components=3 -C "$runtime_root" --no-same-owner
[[ -f "$runtime_root/lib/x86_64-linux-gnu/omc/libfmilib.a" && \
   -f "$runtime_root/lib/x86_64-linux-gnu/omc/libOpenModelicaFMIRuntimeC.a" && \
   -f "$runtime_root/lib/x86_64-linux-gnu/omc/cpp/libOMCppOMCFactory.a" ]] || fail 'same-build static link libraries are missing'
install -d -m 0755 "$runtime_root/share/omc/sources/c/external_solvers" "$runtime_root/share/doc/openmodelica"
install -m 0644 "$script_dir/assets/minpackP.h" "$runtime_root/share/omc/sources/c/external_solvers/minpackP.h"
install -m 0644 "$script_dir/assets/CopyrightMINPACK.txt" "$runtime_root/share/doc/openmodelica/CopyrightMINPACK.txt"
ln -sfn "$runtime_root" /opt/swe-gui/app
ln -sfn /usr/lib/x86_64-linux-gnu/libz.so "$runtime_root/lib/x86_64-linux-gnu/omc/libzlib.so"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/openmodelica"

# The ordinary OpenModelica package search includes the qa user's library directory.
install -d -o qa -g qa -m 0755 /home/qa/.openmodelica "$msl_root"
tar -xzf "$msl_archive" -C "$msl_root" --no-same-owner
for version in 4.0.0 4.1.0; do
  for package in Modelica ModelicaServices Complex; do
    library="$msl_root/$package $version+maint.om"
    [[ -f "$library/package.mo" ]] || fail "missing public library: $library"
    chown -R qa:qa "$library"
    chmod -R a+rX "$library"
  done
done

version="$(/opt/swe-gui/app/bin/omc --version)" || fail 'fixed omc cannot report its version'
[[ "$version" == *85dbf75* ]] || fail "omc version does not identify the frozen commit: $version"
python3 - "$app_root/install-receipt.json" "$version" "$archive_sha" "$source_commit" <<'PY'
import datetime
import hashlib
import json
from pathlib import Path
import sys

receipt_path, version, archive_sha, source_commit = sys.argv[1:]
binary = Path('/opt/swe-gui/app/bin/omc')
record = {
    'app': 'openmodelica',
    'build_result': 'success',
    'source_commit': source_commit,
    'version': version,
    'build_attempt': 'bundled build',
    'runtime_archive_sha256': archive_sha,
    'omc_binary_sha256': hashlib.sha256(binary.read_bytes()).hexdigest(),
    'installed_at_utc': datetime.datetime.now(datetime.timezone.utc).isoformat(),
    'entrypoint': '/opt/swe-gui/bin/openmodelica',
}
receipt_path = Path(receipt_path)
receipt_path.write_text(json.dumps(record, indent=2) + '\n', encoding='utf-8')
receipt_path.chmod(0o644)
PY
chmod -R a+rX "$runtime_root"
printf 'OpenModelica installed at %s; %s\n' "$source_commit" "$version"
