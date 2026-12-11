#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/xfce4taskmanager
build_root=/var/lib/swe-gui/build/xfce4taskmanager
launcher=/opt/swe-gui/bin/xfce4taskmanager
archive="$script_dir/assets/runtime-bundle.tar.gz"
commit=cd447f3d14056fef94d780d927f3ca179d1c5c95
archive_sha=ec4f30553d8b0478f6a4f2f090ea40ce2100df18f1fba45ef53e5a292a9b20b7
binary_sha=0e576e8708dea4ae6ec8277f4e7a67c4bcabc44f30e2730519deadccf6c6466c

[[ "$(id -u)" -eq 0 ]] || { echo 'Install requires root' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Requires Ubuntu 22.04' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Requires x86_64' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
python3 - "$archive" <<'PY'
import pathlib, sys, tarfile
with tarfile.open(sys.argv[1], 'r:gz') as archive:
    for member in archive:
        path = pathlib.PurePosixPath(member.name)
        allowed = member.name.startswith('opt/swe-gui/app/') or (member.isdir() and member.name in ('opt/swe-gui/app', 'opt/swe-gui/apps', 'opt/swe-gui/bin'))
        if path.is_absolute() or '..' in path.parts or not allowed:
            raise SystemExit('Unexpected runtime archive path')
        if not (member.isfile() or member.isdir() or member.issym()):
            raise SystemExit('Unexpected runtime archive member')
PY
install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" /opt/swe-gui/bin
if [[ ! -x /opt/swe-gui/app/bin/xfce4-taskmanager ]] || ! printf '%s  %s\n' "$binary_sha" /opt/swe-gui/app/bin/xfce4-taskmanager | sha256sum --status --check -; then
    tar -xzf "$archive" -C /
fi
printf '%s  %s\n' "$binary_sha" /opt/swe-gui/app/bin/xfce4-taskmanager | sha256sum --status --check -
install -m 0755 "$script_dir/launcher.sh" "$launcher"
install -m 0644 "$script_dir/assets/runtime.json" "$build_root/runtime.json"
python3 - "$build_root/runtime.json" "$app_root/install-receipt.json" "$commit" "$binary_sha" "$archive_sha" <<'PY'
import datetime, hashlib, json, pathlib, sys
build, receipt_name, commit, binary_sha, archive_sha = sys.argv[1:]
receipt = pathlib.Path(receipt_name)
source = json.loads(pathlib.Path(build).read_text())
if source.get('status') != 'passed' or source.get('commit_sha') != commit or source.get('observed_commit_sha') != commit:
    raise SystemExit('Frozen build receipt does not match fixed source')
binary = pathlib.Path('/opt/swe-gui/app/bin/xfce4-taskmanager')
if hashlib.sha256(binary.read_bytes()).hexdigest() != binary_sha:
    raise SystemExit('Installed binary identity mismatch')
data = {
    'app': 'xfce4taskmanager', 'build_result': 'success', 'source_commit': commit,
    'version': '1.6.0-dev', 'installed_at_utc': datetime.datetime.now(datetime.timezone.utc).isoformat(),
    'binary_path': str(binary), 'binary_sha256': binary_sha,
    'runtime_archive_sha256': archive_sha
}
receipt.write_text(json.dumps(data, indent=2) + '\n')
receipt.chmod(0o644)
PY
