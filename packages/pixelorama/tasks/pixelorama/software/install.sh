#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/pixelorama
app_root=/opt/swe-gui/apps/pixelorama
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/pixelorama-runtime.tar.gz"
source_commit=e2529b4e21a63d56ce0b1c5c7e91da6bfbe00957
archive_sha=2ebb3aae6d3d7eab76cf195bf9e78722bc304c8ea6a62ecbf1cb9510c1f4beee
binary_sha=2cb27aee3f7fdf763d0ae16972f6975606959a071f4cd33f6ef1429eb8385049
pck_sha=1a28c4a282533f5cbf227579945a5bcd9e7baf9cf3a692b81f9cecaa59aa64fe

[[ "$(id -u)" == 0 ]] || { printf 'Pixelorama install requires root\n' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { printf 'Pixelorama package requires x86_64\n' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { printf 'Pixelorama package requires Ubuntu 22.04\n' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$app_root/bin" "$bin_root"

if [[ ! -x "$app_root/bin/Pixelorama.x86_64" || ! -f "$app_root/bin/Pixelorama.pck" ]] ||
   ! printf '%s  %s\n' "$binary_sha" "$app_root/bin/Pixelorama.x86_64" | sha256sum --status --check - ||
   ! printf '%s  %s\n' "$pck_sha" "$app_root/bin/Pixelorama.pck" | sha256sum --status --check -; then
  rm -rf -- "$build_root/unpack"
  install -d -o root -g root -m 0700 "$build_root/unpack"
  tar -xzf "$archive" -C "$build_root/unpack" --no-same-owner
  staged="$build_root/unpack/opt/swe-gui/app/bin"
  printf '%s  %s\n' "$binary_sha" "$staged/Pixelorama.x86_64" | sha256sum --status --check -
  printf '%s  %s\n' "$pck_sha" "$staged/Pixelorama.pck" | sha256sum --status --check -
  install -m 0755 "$staged/Pixelorama.x86_64" "$app_root/bin/Pixelorama.x86_64"
  install -m 0644 "$staged/Pixelorama.pck" "$app_root/bin/Pixelorama.pck"
  cp -a "$staged/pixelorama_data" "$app_root/bin/pixelorama_data"
  chmod -R a+rX "$app_root/bin/pixelorama_data"
  rm -rf -- "$build_root/unpack"
fi

cat > "$bin_root/pixelorama" <<'SH'
#!/usr/bin/env bash
set -Eeuo pipefail
exec /opt/swe-gui/apps/pixelorama/bin/Pixelorama.x86_64 --rendering-method gl_compatibility "$@"
SH
chmod 0755 "$bin_root/pixelorama"

python3 - "$app_root/install-receipt.json" "$source_commit" "$archive_sha" "$binary_sha" "$pck_sha" <<'PY'
import datetime
import json
import os
from pathlib import Path
import sys
import tempfile

path = Path(sys.argv[1])
receipt = {
    "app": "pixelorama",
    "build_result": "success",
    "source_commit": sys.argv[2],
    "version": "v1.2.5-dev",
    "build_identity": "accepted Godot 4.7.1 source export at bundled build",
    "runtime_archive_sha256": sys.argv[3],
    "binary_sha256": sys.argv[4],
    "pck_sha256": sys.argv[5],
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
}
fd, temporary = tempfile.mkstemp(prefix=".receipt-", dir=path.parent)
try:
    with os.fdopen(fd, "w", encoding="utf-8") as stream:
        json.dump(receipt, stream, indent=2)
        stream.write("\n")
    os.chmod(temporary, 0o644)
    os.replace(temporary, path)
finally:
    if os.path.exists(temporary):
        os.unlink(temporary)
PY

# BEGIN INPUT FIXTURES
fixture_script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
fixture_source="$fixture_script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/pixelorama
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
# END INPUT FIXTURES
