#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/imagej
build_root=/var/lib/swe-gui/build/imagej
bin_root=/opt/swe-gui/bin
jar_asset="$script_dir/assets/opt/swe-gui/app/lib/ij.jar"
jar_sha=b5d4b580410e36c9a8f7b9015a32ca4630eb0116f5e105a853f8b837f37b5a93
source_commit=5a2d47f3443d0f6e2e132c7907432c18baeb9319

[[ "$(id -u)" == 0 ]] || { echo 'ImageJ installer requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'ImageJ package requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || {
  echo 'ImageJ package requires Ubuntu 22.04' >&2; exit 1;
}
[[ -f "$jar_asset" ]] || { echo 'Fixed ImageJ jar missing' >&2; exit 1; }
printf '%s  %s\n' "$jar_sha" "$jar_asset" | sha256sum --status --check -

if [[ ! -x /usr/lib/jvm/java-8-openjdk-amd64/bin/java ]]; then
  export DEBIAN_FRONTEND=noninteractive
  [[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
  /opt/swe-gui/bin/apt-build update
  /opt/swe-gui/bin/apt-build install -y --no-install-recommends openjdk-8-jre
fi
java_bin=/usr/lib/jvm/java-8-openjdk-amd64/bin/java
"$java_bin" -version 2>&1 | grep -q '1\.8\.' || {
  echo 'Required Java 8 runtime unavailable' >&2; exit 1;
}

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root/lib" "$bin_root"
stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
install -m 0644 "$jar_asset" "$stage/ij.jar"
printf '%s  %s\n' "$jar_sha" "$stage/ij.jar" | sha256sum --status --check -
install -m 0644 "$stage/ij.jar" "$app_root/lib/ij.jar"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/imagej"
printf '%s  %s\n' "$jar_sha" "$app_root/lib/ij.jar" | sha256sum --status --check -

python3 - "$app_root/install-receipt.json" "$source_commit" "$jar_sha" <<'PY'
import datetime
import json
from pathlib import Path
import sys

path = Path(sys.argv[1])
receipt = {
    "app": "imagej",
    "build_result": "success",
    "source_commit": sys.argv[2],
    "version": "1.54n",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "build_identity": {
        "kind": "verified_prebuilt_jar",
        "jar_sha256": sys.argv[3],
        "jar_path": "/opt/swe-gui/apps/imagej/lib/ij.jar"
    },
    "entrypoint": "/opt/swe-gui/bin/imagej"
}
path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
path.chmod(0o644)
PY

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/imagej
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
