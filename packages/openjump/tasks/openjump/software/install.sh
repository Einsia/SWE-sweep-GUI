#!/usr/bin/env bash
set -Eeuo pipefail

slug=openjump
pin=3270477871b65312ddd81b06d64057747f4f8c28
archive_sha=264fc33bca6cc716fecc513efb732e689de905cacd5cbea80b59f5682edf75ca
receipt_sha=4bbbd05b3afd31069f16c565c3688d91218601949ecc3367dd369020e2fbad58
software_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
build_dir=/var/lib/swe-gui/build/$slug
app_dir=/opt/swe-gui/apps/$slug
bin_dir=/opt/swe-gui/bin

test "$(id -u)" -eq 0
printf '%s  %s\n' "$archive_sha" "$software_dir/assets/runtime-bundle.tar.gz" | sha256sum -c -
printf '%s  %s\n' "$receipt_sha" "$software_dir/assets/runtime.json" | sha256sum -c -
python3 - "$software_dir/assets/runtime.json" "$pin" <<'PY'
import json, sys
receipt = json.load(open(sys.argv[1], encoding="utf-8"))
expected = sys.argv[2]
assert receipt.get("commit_sha") == expected or receipt.get("observed_commit_sha") == expected, "build receipt pin mismatch"
PY

export DEBIAN_FRONTEND=noninteractive
[[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
/opt/swe-gui/bin/apt-build update
/opt/swe-gui/bin/apt-build install -y --no-install-recommends openjdk-17-jre
install -d -m 0700 "$build_dir"
stage=$(mktemp -d "$build_dir/stage.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
tar -xzf "$software_dir/assets/runtime-bundle.tar.gz" -C "$stage" --strip-components=3 opt/swe-gui/app
test -s "$stage/classes/SmokeLauncher.class"
test -s "$stage/config/default-plugins.xml"
test -d "$stage/extensions/BeanTools"
install -d "$bin_dir" /opt/swe-gui/manuals/$slug
tar -xzf "$software_dir/manuals.tar.gz" -C "/opt/swe-gui/manuals/$slug"
install -d -m 0755 "/opt/swe-gui/materials/$slug"
install -m 0644 "$software_dir/materials/places.tsv" "/opt/swe-gui/materials/$slug/places.tsv"
rm -rf -- "$app_dir"
mv -- "$stage" "$app_dir"
trap - EXIT
install -m 0755 "$software_dir/launcher.sh" "$bin_dir/$slug"
java_version=$(/usr/bin/java -version 2>&1 | head -1)
python3 - "$app_dir/install-receipt.json" "$pin" "$archive_sha" "$java_version" <<'PY'
import json, sys
from datetime import datetime, timezone
path, pin, archive, java = sys.argv[1:]
value = {"app": "openjump", "build_result": "success", "source_commit": pin,
         "version": "OpenJUMP 2.2.1",
         "runtime_archive_sha256": archive, "java_version": java,
         "installed_at": datetime.now(timezone.utc).isoformat()}
with open(path, "w", encoding="utf-8") as stream:
    json.dump(value, stream, indent=2)
    stream.write("\n")
PY
chmod -R a+rX "$app_dir" "/opt/swe-gui/manuals/$slug"

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/openjump
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
