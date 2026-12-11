#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/logisim
bin_root=/opt/swe-gui/bin
build_root=/var/lib/swe-gui/build/logisim
jar="$script_dir/assets/logisim-evolution.jar"
jar_sha=f6fd9a7b878037e123ca2e1151d04abf4e67d01cc999645effcbb2c922c5f465
pin=b2fc1e3c35ca0a0d03c285b15a91e937330c3fa2

[[ "$(id -u)" == 0 ]] || { echo 'Logisim install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Logisim install requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Logisim install requires Ubuntu 22.04' >&2; exit 1; }
[[ -f "$jar" ]] || { echo 'Fixed JAR asset is missing' >&2; exit 1; }
printf '%s  %s\n' "$jar_sha" "$jar" | sha256sum --status --check -

if [[ ! -x /usr/lib/jvm/java-21-openjdk-amd64/bin/java ]]; then
  export DEBIAN_FRONTEND=noninteractive
  ubuntu_sources=/opt/swe-gui/apt/logisim-ubuntu.list
  [[ -r /usr/share/keyrings/ubuntu-archive-keyring.gpg ]] || { echo 'Ubuntu archive keyring is missing' >&2; exit 1; }
  install -d -o root -g root -m 0755 /opt/swe-gui/apt
  cat > "$ubuntu_sources" <<'APT'
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy-updates main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://security.ubuntu.com/ubuntu/ jammy-security main restricted universe multiverse
APT
  apt_ubuntu() { apt-get -o "Dir::Etc::sourcelist=$ubuntu_sources" -o Dir::Etc::sourceparts=- "$@"; }
  apt_ubuntu update
  apt_ubuntu install -y --no-install-recommends openjdk-21-jre
fi
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root/lib" "$bin_root"
install -m 0644 "$jar" "$app_root/lib/logisim-evolution.jar"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/logisim"
printf '%s  %s\n' "$jar_sha" "$app_root/lib/logisim-evolution.jar" | sha256sum --status --check -

python3 - "$app_root/install-receipt.json" "$build_root/install.json" "$pin" "$jar_sha" <<'PY'
import datetime
import json
import os
from pathlib import Path
import sys
import tempfile

public, private, pin, jar_sha = map(str, sys.argv[1:])
receipt = {
    "app": "logisim",
    "status": "installed",
    "build_result": "success",
    "source_commit": pin,
    "version": "v4.2.0dev",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "binary_path": "/opt/swe-gui/apps/logisim/lib/logisim-evolution.jar",
    "binary_sha256": jar_sha,
    "entrypoint": "/opt/swe-gui/bin/logisim",
    "provenance": "Exact pinned historical public runtime JAR; installed byte hash verified locally."
}
for destination, mode in ((private, 0o600), (public, 0o644)):
    path = Path(destination)
    with tempfile.NamedTemporaryFile("w", encoding="utf-8", dir=path.parent, prefix=".receipt-", delete=False) as stream:
        json.dump(receipt, stream, indent=2)
        stream.write("\n")
        temporary = stream.name
    os.chmod(temporary, mode)
    os.replace(temporary, path)
PY

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/logisim
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
