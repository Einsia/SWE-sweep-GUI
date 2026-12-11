#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app=bespokesynth
pin=a99ef727934f0937f43b37e2de551b4fcee367c3
runtime_sha=8b38560a995bd8a2242821a65a58badde3929e81049307f10b025a612a70c723
binary_sha=8917c889a2579a040bc2eee6451acc6f86085e95221b7a783ad07dc50dbea924
build_root=/var/lib/swe-gui/build/bespokesynth
app_root=/opt/swe-gui/apps/bespokesynth
legacy_root=/opt/swe-gui/app
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/runtime-bundle.tar.gz"

[[ $(id -u) == 0 ]] || { printf 'Install as root\n' >&2; exit 1; }
[[ $(uname -m) == x86_64 ]] || { printf 'Requires x86_64\n' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { printf 'Requires Ubuntu 22.04\n' >&2; exit 1; }
/opt/swe-gui/bin/apt-build update -qq
DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  libpython3.10 libusb-1.0-0 libasound2 libasound2-plugins libfreetype6 \
  libgl1 libgl1-mesa-dri libstdc++6 libpulse0 libjack-jackd2-0 \
  pulseaudio pulseaudio-utils
printf '%s  %s\n' "$runtime_sha" "$archive" | sha256sum --status -c -
python3 - "$archive" <<'PY'
import pathlib, sys, tarfile
with tarfile.open(sys.argv[1], 'r:gz') as archive:
    for member in archive:
        path = pathlib.PurePosixPath(member.name)
        if path.is_absolute() or '..' in path.parts or not (member.isfile() or member.isdir()):
            raise SystemExit(f'Unexpected runtime archive member: {member.name}')
        empty_parent = member.isdir() and path.parts in {
            ('opt', 'swe-gui', 'apps'), ('opt', 'swe-gui', 'bin')
        }
        if path.parts[:3] != ('opt', 'swe-gui', 'app') and not empty_parent:
            raise SystemExit(f'Unexpected runtime archive path: {member.name}')
PY

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
stage="$(mktemp -d "$build_root/runtime.XXXXXXXX")"
tar -xzf "$archive" -C "$stage" --no-same-owner
test -x "$stage/opt/swe-gui/app/bin/BespokeSynth"
printf '%s  %s\n' "$binary_sha" "$stage/opt/swe-gui/app/bin/BespokeSynth" | sha256sum --status -c -

# The archived public runtime is the exact binary already used for fixed-pin QA.
cp -a "$stage/opt/swe-gui/app/." "$app_root/"
if [[ -e "$legacy_root" || -L "$legacy_root" ]]; then
  [[ -L "$legacy_root" && "$(readlink -f -- "$legacy_root")" == "$app_root" ]] || {
    printf 'Unexpected existing install prefix: %s\n' "$legacy_root" >&2
    exit 1
  }
else
  ln -s -- "$app_root" "$legacy_root"
fi
test -d "$legacy_root/share/BespokeSynth/resource"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/$app"
printf '%s  %s\n' "$binary_sha" "$app_root/bin/BespokeSynth" | sha256sum --status -c -
python3 - "$app_root/install-receipt.json" "$pin" "$runtime_sha" "$binary_sha" <<'PY'
from datetime import datetime, timezone
import json, os, sys, tempfile
path, pin, runtime_sha, binary_sha = sys.argv[1:]
record = {
    'app': 'bespokesynth', 'build_result': 'success', 'status': 'installed',
    'source_commit': pin, 'version': f'fixed development build {pin}',
    'build_attempt': 'bundled build',
    'runtime_archive_sha256': runtime_sha, 'binary_sha256': binary_sha,
    'binary_path': '/opt/swe-gui/apps/bespokesynth/bin/BespokeSynth',
    'installed_at_utc': datetime.now(timezone.utc).isoformat(),
}
fd, temp = tempfile.mkstemp(prefix='.install-receipt.', dir=os.path.dirname(path))
try:
    with os.fdopen(fd, 'w', encoding='utf-8') as stream:
        json.dump(record, stream, indent=2)
        stream.write('\n')
    os.chmod(temp, 0o644)
    os.replace(temp, path)
finally:
    if os.path.exists(temp):
        os.unlink(temp)
PY
rm -rf -- "$stage"
