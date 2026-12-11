#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
asset="$script_dir/assets/public-runtime-bundle.tar.gz"
build_root=/var/lib/swe-gui/build/losslesscut
app_root=/opt/swe-gui/apps/losslesscut
bin_root=/opt/swe-gui/bin
archive_sha=de8b6cef9423b9bc00dd71e2af4554e506c6bbe3026c36f6709e537d0a6aec31
binary_sha=20ade1ca5fd2b86d29cccf9230063a1ef9771dacc89468fc1b229038b8c10673
asar_sha=19eede7efa61bb885020d9bd7e5e8a04b50571afc88a7462c50defce38d76188
pin=61d13a7cce714963fca3de0d96aa396c434cd108

[[ "$(id -u)" == 0 ]] || { echo 'Run as root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Requires x86_64 Ubuntu' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$asset" | sha256sum -c -

export DEBIAN_FRONTEND=noninteractive
apt-get update -o Dir::Etc::sourceparts=-
apt-get install -y --no-install-recommends libgtk-3-0 libnss3 libxss1 libxtst6 libasound2 libgbm1 libdrm2 libxkbcommon0 ffmpeg
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$app_root/runtime" "$bin_root"
private_runtime="$build_root/extracted/opt/swe-gui/app/runtime"
install -d -o root -g root -m 0700 "$build_root/extracted"
tar -xzf "$asset" -C "$build_root/extracted" --no-same-owner
[[ -x "$private_runtime/losslesscut" && -f "$private_runtime/resources/app.asar" ]] || {
  echo 'Fixed runtime archive is incomplete' >&2; exit 1;
}
printf '%s  %s\n' "$binary_sha" "$private_runtime/losslesscut" | sha256sum -c -
printf '%s  %s\n' "$asar_sha" "$private_runtime/resources/app.asar" | sha256sum -c -
cp -a "$private_runtime/." "$app_root/runtime/"
chmod 4755 "$app_root/runtime/chrome-sandbox"
install -o root -g root -m 0755 "$script_dir/launcher.sh" "$bin_root/losslesscut"

cat > "$app_root/install-receipt.json" <<EOF
{
  "app": "losslesscut",
  "build_result": "success",
  "source_commit": "$pin",
  "version": "3.70.2",
  "runtime_archive_sha256": "$archive_sha",
  "binary_sha256": "$binary_sha",
  "app_asar_sha256": "$asar_sha",
  "build_identity": "selected-build bundled build; unmodified public runtime derivative",
  "installed_at_utc": "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
}
EOF
chmod 0644 "$app_root/install-receipt.json"
rm -rf -- "$build_root/extracted"

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/losslesscut
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
