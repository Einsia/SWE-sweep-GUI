#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/qalculateqt
legacy_root=/opt/swe-gui/app
build_root=/var/lib/swe-gui/build/qalculateqt
binary="$app_root/bin/qalculate-qt"
archive="$script_dir/assets/runtime-bundle.tar.gz"
bundle_sha=c66debfbbe7975e9fcc31514d00bbf6c4c1debd5ec9246650a26480fcb146bb2
binary_sha=29a509905c59bbfdd9ab63fecbfed4003af8d4318f0bc7fa4b850793ada1c49d
source_commit=46a979c19cd4892ca4c060ef5f98a142430966ce

[[ "$(id -u)" == 0 ]] || { echo 'Install as root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$bundle_sha" "$archive" | sha256sum --check --status
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 /opt/swe-gui/apps /opt/swe-gui/bin

if [[ -x "$binary" ]] && printf '%s  %s\n' "$binary_sha" "$binary" | sha256sum --check --status; then
  if [[ ! -e "$legacy_root" && ! -L "$legacy_root" ]]; then
    ln -s -- "$app_root" "$legacy_root"
  fi
else
  [[ ! -e "$legacy_root" && ! -L "$legacy_root" ]] || { echo 'Existing /opt/swe-gui/app prevents fixed bundle installation' >&2; exit 1; }
  [[ ! -e "$app_root" && ! -L "$app_root" ]] || { echo 'Existing qalculateqt installation differs from fixed build' >&2; exit 1; }
  [[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
  DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build update
  DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build install -y --no-install-recommends \
    ca-certificates python3 libqt5core5a libqt5gui5 libqt5widgets5 libqt5svg5 libqt5network5 \
    libqt5printsupport5 libqt5xml5 libcln6 libmpfr6 libgmp10 libcurl4 libxml2 libicu70
  stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
  trap 'rm -rf -- "$stage"' EXIT
  tar -xzf "$archive" -C "$stage" opt/swe-gui/app
  test -x "$stage/opt/swe-gui/app/bin/qalculate-qt"
  printf '%s  %s\n' "$binary_sha" "$stage/opt/swe-gui/app/bin/qalculate-qt" | sha256sum --check --status
  mv -- "$stage/opt/swe-gui/app" "$app_root"
  ln -s -- "$app_root" "$legacy_root"
fi

[[ -L "$legacy_root" && "$(readlink -- "$legacy_root")" == "$app_root" ]] || { echo 'Fixed app compatibility path mismatch' >&2; exit 1; }
printf '%s  %s\n' "$binary_sha" "$binary" | sha256sum --check --status
install -d -o root -g root -m 0700 "$build_root/development"
if [[ -d "$app_root/include" ]]; then
  mv -- "$app_root/include" "$build_root/development/include"
fi
if [[ -d "$app_root/lib/pkgconfig" ]]; then
  mv -- "$app_root/lib/pkgconfig" "$build_root/development/pkgconfig"
fi
if [[ -f "$app_root/lib/libqalculate.la" ]]; then
  mv -- "$app_root/lib/libqalculate.la" "$build_root/development/libqalculate.la"
fi
version_output="$(QT_QPA_PLATFORM=offscreen LD_LIBRARY_PATH="$app_root/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" "$binary" --version)"
[[ "$version_output" == *5.3.0* ]] || { echo "Unexpected Qalculate Qt version: $version_output" >&2; exit 1; }
install -o root -g root -m 0755 "$script_dir/launcher.sh" /opt/swe-gui/bin/qalculateqt
install -d -o root -g root -m 0755 /opt/swe-gui/manuals/qalculateqt
tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/qalculateqt
python3 - "$app_root/install-receipt.json" "$source_commit" "$bundle_sha" "$binary_sha" "$version_output" <<'PY'
import datetime
import json
import pathlib
import sys

destination = pathlib.Path(sys.argv[1])
receipt = {
    "app": "qalculateqt",
    "build_result": "success",
    "source_commit": sys.argv[2],
    "version": "5.3.0",
    "libqalculate_version": "5.2.0",
    "build_attempt": "bundled build",
    "runtime_bundle_sha256": sys.argv[3],
    "binary_sha256": sys.argv[4],
    "version_output": sys.argv[5],
    "installed_at": datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
destination.write_text(json.dumps(receipt, indent=2) + "\n")
PY
chmod 0644 "$app_root/install-receipt.json"
