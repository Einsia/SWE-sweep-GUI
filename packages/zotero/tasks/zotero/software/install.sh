#!/usr/bin/env bash
set -Eeuo pipefail

slug=zotero
pin=620d1b96b91d2bba69feeefb6f1bdfcf4b67adf3
bundle_sha=d7072f38259a1eddccb3c3144c08793aaa8bc9c5360973288fa460892c32af79
binary_sha=606b986cb850244f38e4847024f367c3f4748e7b2971d298b771613b21acbb18
software_dir="$(cd "$(dirname "$0")" && pwd)"
bundle="$software_dir/assets/runtime-bundle.tar.gz"
install_dir="/opt/swe-gui/apps/$slug"
build_dir="/var/lib/swe-gui/build/$slug"

test "$(id -u)" -eq 0
printf '%s  %s\n' "$bundle_sha" "$bundle" | sha256sum -c -
install -d -m 0700 "$build_dir"
stage="$(mktemp -d "$build_dir/stage.XXXXXXXX")"
trap 'rm -rf "$stage"' EXIT
tar -xzf "$bundle" -C "$stage" --strip-components=3 opt/swe-gui/app
printf '%s  %s\n' "$binary_sha" "$stage/zotero-bin" | sha256sum -c -
version="$(sed -n 's/^Version=//p' "$stage/app/application.ini")"
build_id="$(sed -n 's/^BuildID=//p' "$stage/app/application.ini")"
test "$version" = 8.0.SOURCE.620d1b9
test "$build_id" = 20261117111644

apt_sources=(-o Dir::Etc::sourcelist=/etc/apt/sources.list -o Dir::Etc::sourceparts=-)
apt-get "${apt_sources[@]}" update -qq
DEBIAN_FRONTEND=noninteractive apt-get "${apt_sources[@]}" install -y --no-install-recommends \
  libgtk-3-0 libdbus-glib-1-2 libnss3 libnspr4 libasound2 libxss1 \
  libxt6 libxcomposite1 libxdamage1 libxfixes3 libxrender1 libxtst6 \
  libgbm1 libatk-bridge2.0-0 libatspi2.0-0
install -d -m 0755 /opt/swe-gui/apps /opt/swe-gui/bin "$install_dir"
cp -a "$stage/." "$install_dir/"
chmod 0755 "$install_dir"
install -m 0755 "$software_dir/launcher.sh" "/opt/swe-gui/bin/$slug"
test "$(sha256sum "$install_dir/zotero-bin" | cut -d' ' -f1)" = "$binary_sha"

PIN="$pin" VERSION="$version" BUILD_ID="$build_id" BUNDLE_SHA="$bundle_sha" \
BINARY_SHA="$binary_sha" INSTALL_DIR="$install_dir" python3 - <<'PY'
import json
import os
from pathlib import Path

receipt = {
    "app": "zotero",
    "build_result": "success",
    "source_commit": os.environ["PIN"],
    "version": os.environ["VERSION"],
    "build_id": os.environ["BUILD_ID"],
    "runtime_bundle_sha256": os.environ["BUNDLE_SHA"],
    "executable_sha256": os.environ["BINARY_SHA"],
    "build_identity": "bundled build",
}
Path(os.environ["INSTALL_DIR"], "install-receipt.json").write_text(
    json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
PY

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/zotero
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES

# BEGIN OPTIONAL DEPENDENCIES
recovery_apt_sources=(-o Dir::Etc::sourcelist=/etc/apt/sources.list -o Dir::Etc::sourceparts=-)
apt-get "${recovery_apt_sources[@]}" update -qq
DEBIAN_FRONTEND=noninteractive apt-get "${recovery_apt_sources[@]}" install -y --no-install-recommends fonts-opensymbol=2:102.12+LibO7.3.7-0ubuntu0.22.04.13 liblibreoffice-java=1:7.3.7-0ubuntu0.22.04.13 libreoffice-base-core=1:7.3.7-0ubuntu0.22.04.13 libreoffice-common=1:7.3.7-0ubuntu0.22.04.13 libreoffice-core=1:7.3.7-0ubuntu0.22.04.13 libreoffice-java-common=1:7.3.7-0ubuntu0.22.04.13 libreoffice-style-colibre=1:7.3.7-0ubuntu0.22.04.13 libreoffice-writer=1:7.3.7-0ubuntu0.22.04.13 libuno-cppu3=1:7.3.7-0ubuntu0.22.04.13 libuno-cppuhelpergcc3-3=1:7.3.7-0ubuntu0.22.04.13 libuno-purpenvhelpergcc3-3=1:7.3.7-0ubuntu0.22.04.13 libuno-sal3=1:7.3.7-0ubuntu0.22.04.13 libuno-salhelpergcc3-3=1:7.3.7-0ubuntu0.22.04.13 libunoloader-java=1:7.3.7-0ubuntu0.22.04.13 uno-libs-private=1:7.3.7-0ubuntu0.22.04.13 ure-java=1:7.3.7-0ubuntu0.22.04.13 ure=1:7.3.7-0ubuntu0.22.04.13 openjdk-11-jre
test -f /opt/swe-gui/apps/zotero/integration/libreoffice/Zotero_LibreOffice_Integration.oxt
install -d -m 0755 -o qa -g qa /home/qa/.config/libreoffice/4
cd /home/qa
runuser -u qa -- env JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64 /usr/bin/unopkg -env:UserInstallation=file:///home/qa/.config/libreoffice/4 add --suppress-license /opt/swe-gui/apps/zotero/integration/libreoffice/Zotero_LibreOffice_Integration.oxt
runuser -u qa -- env JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64 /usr/bin/unopkg -env:UserInstallation=file:///home/qa/.config/libreoffice/4 validate org.Zotero.integration.openoffice
runuser -u qa -- env JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64 /usr/bin/unopkg -env:UserInstallation=file:///home/qa/.config/libreoffice/4 list org.Zotero.integration.openoffice
# END OPTIONAL DEPENDENCIES
