#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
archive="$script_dir/assets/runtime-bundle.tar.gz"
archive_sha=a0d81a6e75453d185bf2a6ab919f3b73ae77c348f3d609cecd447095d48dd868
pin=a6d838686a13c6eb2a1e3eabb103ce3a6f99bda5
app_root=/opt/swe-gui/apps/spyder
legacy_root=/opt/swe-gui/app
private_root=/var/lib/swe-gui/build/spyder

[[ $(id -u) == 0 ]] || { echo 'Spyder install requires root' >&2; exit 1; }
[[ $(uname -m) == x86_64 ]] || { echo 'Spyder runtime requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 22.04 ]] || { echo 'Spyder runtime requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
export DEBIAN_FRONTEND=noninteractive
apt-get -o Dir::Etc::sourceparts=- update
apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  ca-certificates libegl1 libopengl0 libgl1 libxkbcommon-x11-0 \
  libxcb-xinerama0 libxcb-cursor0 libnss3 libasound2
install -d -o root -g root -m 0700 "$private_root"
install -d -o root -g root -m 0755 /opt/swe-gui/apps /opt/swe-gui/bin /opt/swe-gui/manuals

if [[ -e $legacy_root && ! -L $legacy_root ]]; then
  echo "Existing $legacy_root is not a package symlink" >&2
  exit 1
fi
if [[ -L $legacy_root && $(readlink "$legacy_root") != "$app_root" ]]; then
  echo "Existing $legacy_root points to another application" >&2
  exit 1
fi

if [[ ! -f $private_root/archive.sha256 ]] || ! cmp -s "$private_root/archive.sha256" <(printf '%s\n' "$archive_sha"); then
  rm -rf -- "$app_root"
  stage=$(mktemp -d "$private_root/stage.XXXXXXXX")
  trap 'rm -rf -- "$stage"' EXIT
  tar -xzf "$archive" -C "$stage" --no-same-owner
  [[ -L $stage/opt/swe-gui/app/venv/bin/python && -f $stage/opt/swe-gui/app/python/cpython-3.12.11-linux-x86_64-gnu/bin/python3.12 ]] || {
    echo 'Runtime Python missing' >&2; exit 1;
  }
  mv "$stage/opt/swe-gui/app" "$app_root"
  printf '%s\n' "$archive_sha" > "$private_root/archive.sha256"
fi
ln -sfn "$app_root" "$legacy_root"

# The frozen venv contains absolute paths to /opt/swe-gui/app.
python="$legacy_root/venv/bin/python"
[[ -x $python ]] || { echo 'Frozen Python unavailable' >&2; exit 1; }
observed=$(
  "$python" - <<'PY'
from importlib.metadata import version
import spyder
print(version('spyder'))
PY
)
[[ $observed == 6.2.0a4.dev0 ]] || { echo "Unexpected Spyder version: $observed" >&2; exit 1; }

install -m 0755 "$script_dir/launcher.sh" /opt/swe-gui/bin/spyder
install -o root -g root -m 0755 "$script_dir/broker.py" /opt/swe-gui/bin/spyder-broker
install -o root -g root -m 0644 "$script_dir/swe-sweep-gui-spyder-netns.service" /etc/systemd/system/swe-sweep-gui-spyder-netns.service
install -o root -g root -m 0644 "$script_dir/swe-sweep-gui-spyder-netns.socket" /etc/systemd/system/swe-sweep-gui-spyder-netns.socket
systemctl daemon-reload
systemctl enable --now swe-sweep-gui-spyder-netns.socket
tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals --no-same-owner
python3 - "$app_root/install-receipt.json" "$archive_sha" "$pin" "$observed" <<'PY'
import json
import sys
from datetime import datetime, timezone
from pathlib import Path
path, archive, commit, version = sys.argv[1:]
Path(path).write_text(json.dumps({
    'app': 'spyder', 'build_result': 'success', 'source_commit': commit,
    'version': version, 'runtime_archive_sha256': archive,
    'installed_at_utc': datetime.now(timezone.utc).isoformat(),
    'build_identity': 'selected repair-source-build runtime archive',
}, indent=2) + '\n')
PY
chmod 0644 "$app_root/install-receipt.json"
