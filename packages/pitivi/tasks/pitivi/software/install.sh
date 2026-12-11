#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/pitivi
build_root=/var/lib/swe-gui/build/pitivi
source_commit=6029e58828066b4bc38d7ace63bf94e72f7521ab
runtime_sha=64c7b2321bda50efbfe5bc058ac84a7a1d0285ec110ad80902d1cbaba6f5ba77
garden_sha=dbd0463d9ab281a1852cc091fdb9bf89f8dd65f12fbbd625938255bbe1eccf01

[[ $(id -u) == 0 ]] || { echo 'Pitivi install requires root' >&2; exit 1; }
. /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 22.04 && $(uname -m) == x86_64 ]] || {
  echo 'Pitivi package requires Ubuntu 22.04 x86_64' >&2; exit 1;
}
install -d -o root -g root -m 0700 "$build_root"
install -d -m 0755 /opt/swe-gui/apps /opt/swe-gui/bin /opt/swe-gui/apt
printf '%s  %s\n' "$runtime_sha" "$script_dir/assets/runtime.tar.gz" | sha256sum -c -
printf '%s  %s\n' "$garden_sha" "$script_dir/assets/garden.webm" | sha256sum -c -

if [[ -e /opt/swe-gui/app && ! -L /opt/swe-gui/app ]]; then
  echo '/opt/swe-gui/app is occupied by another installation' >&2
  exit 1
fi
if [[ -L /opt/swe-gui/app && $(readlink /opt/swe-gui/app) != "$app_root" ]]; then
  echo '/opt/swe-gui/app points to another installation' >&2
  exit 1
fi

cat > /opt/swe-gui/apt/pitivi-snapshot.list <<'APT'
deb [check-valid-until=no] https://snapshot.ubuntu.com/ubuntu/20261116T000000Z jammy main restricted universe multiverse
deb [check-valid-until=no] https://snapshot.ubuntu.com/ubuntu/20261116T000000Z jammy-updates main restricted universe multiverse
deb [check-valid-until=no] https://snapshot.ubuntu.com/ubuntu/20261116T000000Z jammy-security main restricted universe multiverse
APT
cat > /opt/swe-gui/apt/pitivi.conf <<'APT'
Dir::Etc::sourcelist "/opt/swe-gui/apt/pitivi-snapshot.list";
Dir::Etc::sourceparts "-";
APT
export DEBIAN_FRONTEND=noninteractive
apt-get -c /opt/swe-gui/apt/pitivi.conf update -qq
dpkg-query -W -f='${binary:Package}\t${Version}\n' > "$build_root/packages-before.tsv"
python3 - "$script_dir/assets/dpkg-manifest.tsv" "$build_root/packages-before.tsv" "$build_root/package-delta.txt" <<'PY'
from pathlib import Path
import sys

def read(path):
    # Guest setup owns the host firewall; its package version is not part of Pitivi.
    return {parts[0]: parts[1] for line in Path(path).read_text().splitlines()
            if len(parts := line.split('\t')) >= 2
            and parts[0].split(':', 1)[0] not in {'nftables', 'libnftables1'}}

wanted, present = read(sys.argv[1]), read(sys.argv[2])
delta = [f'{name}={version}' for name, version in wanted.items() if present.get(name) != version]
Path(sys.argv[3]).write_text('\n'.join(delta) + ('\n' if delta else ''))
PY
if [[ -s "$build_root/package-delta.txt" ]]; then
  mapfile -t packages < "$build_root/package-delta.txt"
  apt-get -c /opt/swe-gui/apt/pitivi.conf install -y --no-remove --no-install-recommends "${packages[@]}"
fi
dpkg-query -W -f='${binary:Package}\t${Version}\n' > "$build_root/packages-after.tsv"
python3 - "$script_dir/assets/dpkg-manifest.tsv" "$build_root/packages-after.tsv" <<'PY'
from pathlib import Path
import sys

def read(path):
    # Guest setup owns the host firewall; its package version is not part of Pitivi.
    return {parts[0]: parts[1] for line in Path(path).read_text().splitlines()
            if len(parts := line.split('\t')) >= 2
            and parts[0].split(':', 1)[0] not in {'nftables', 'libnftables1'}}

wanted, present = read(sys.argv[1]), read(sys.argv[2])
mismatch = {name: (version, present.get(name)) for name, version in wanted.items() if present.get(name) != version}
if mismatch:
    raise SystemExit(f'Pitivi dependency replay mismatch: {len(mismatch)} packages')
PY

stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
tar -xzf "$script_dir/assets/runtime.tar.gz" -C "$stage"
[[ -f "$stage/opt/swe-gui/app/bin/pitivi" ]] || { echo 'Pitivi entry missing' >&2; exit 1; }
[[ ! -e "$app_root" ]] || { echo 'Pitivi app root already exists' >&2; exit 1; }
mv "$stage/opt/swe-gui/app" "$app_root"
ln -s "$app_root" /opt/swe-gui/app
install -m 0755 "$script_dir/launcher.sh" /opt/swe-gui/bin/pitivi
install -d -m 0755 /opt/swe-gui/materials
install -m 0644 "$script_dir/assets/garden.webm" /opt/swe-gui/materials/garden.webm
install -d -m 0755 /opt/swe-gui/manuals/pitivi
tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/pitivi
chmod -R a+rX "$app_root" /opt/swe-gui/manuals/pitivi
python3 - "$app_root/install-receipt.json" "$source_commit" "$runtime_sha" <<'PY'
from datetime import datetime, timezone
import json
from pathlib import Path
import sys

receipt = {
    'app': 'pitivi', 'build_result': 'success', 'source_commit': sys.argv[2],
    'version': '2023.03.1', 'runtime_archive_sha256': sys.argv[3],
    'entrypoint': '/opt/swe-gui/bin/pitivi',
    'host_package_exceptions': ['libnftables1', 'nftables'],
    'installed_at_utc': datetime.now(timezone.utc).isoformat(),
    'build_identity': 'bundled build'
}
Path(sys.argv[1]).write_text(json.dumps(receipt, indent=2) + '\n')
PY
chmod 0644 "$app_root/install-receipt.json"
