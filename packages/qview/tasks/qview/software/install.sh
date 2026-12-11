#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
pin=1055d7ddc145fa465c110f9d884740750cef43b1
archive_sha=b56d35aa58e4138d76ba027b53f833e48f5bb7ee07fe0645f51938715f5cd9fb
binary_sha=ebbb56c36989471672ef0f2d8501ac438b32915154858e2ed1daf467482e02e5
log_root=/var/lib/swe-gui/install/qview
app_root=/opt/swe-gui/apps/qview
bin_root=/opt/swe-gui/bin

[[ "$(id -u)" == 0 ]] || { echo 'qView install requires root' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 && "$(uname -m)" == x86_64 ]] || {
  echo 'qView package requires Ubuntu 22.04 x86_64' >&2; exit 1;
}
printf '%s  %s\n' "$archive_sha" "$script_dir/assets/runtime-bundle.tar.gz" | sha256sum -c -
install -d -o root -g root -m 0700 "$log_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"

apt-get update -qq -o Dir::Etc::sourcelist=/etc/apt/sources.list -o Dir::Etc::sourceparts=-
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  libqt5network5 libqt5x11extras5 libqt5widgets5 libqt5gui5 libqt5core5a \
  libqt5svg5 qt5-image-formats-plugins libx11-6 python3 > "$log_root/apt.log" 2>&1

# The archive contains app-relative regular files and directories only.
python3 - "$script_dir/assets/runtime-bundle.tar.gz" "$binary_sha" <<'PY_CHECK'
import hashlib, pathlib, sys, tarfile
with tarfile.open(sys.argv[1], 'r:gz') as archive:
    names = set()
    for member in archive.getmembers():
        path = pathlib.PurePosixPath(member.name)
        if path.is_absolute() or '..' in path.parts or not (member.isfile() or member.isdir()):
            raise SystemExit('Unsafe runtime archive member: ' + member.name)
        if member.name in names:
            raise SystemExit('Duplicate runtime archive member: ' + member.name)
        names.add(member.name)
    binary = archive.extractfile('bin/qview')
    if binary is None or hashlib.sha256(binary.read()).hexdigest() != sys.argv[2]:
        raise SystemExit('Runtime binary does not match the QA reference build')
PY_CHECK
tar -xzf "$script_dir/assets/runtime-bundle.tar.gz" -C "$app_root" --no-same-owner --same-permissions
chmod 0755 "$app_root/bin" "$app_root/bin/qview"
printf '%s  %s\n' "$binary_sha" "$app_root/bin/qview" | sha256sum -c -
install -m 0755 "$script_dir/launcher.sh" "$bin_root/qview"
install -d -m 0755 /opt/swe-gui/manuals/qview /home/qa/work
tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/qview
install -m 0644 "$script_dir/assets/colors.png" /home/qa/work/colors.png
chown qa:qa /home/qa/work/colors.png
ldd "$app_root/bin/qview" > "$log_root/ldd.txt"
! grep -Fq 'not found' "$log_root/ldd.txt"
python3 - "$app_root/install-receipt.json" "$app_root/bin/qview" "$pin" "$archive_sha" <<'PY_RECEIPT'
import datetime, hashlib, json, pathlib, subprocess, sys
receipt, binary = map(pathlib.Path, sys.argv[1:3])
data = {
    "app": "qview", "status": "installed", "build_result": "success",
    "source_commit": sys.argv[3], "runtime_archive_sha256": sys.argv[4],
    "source_archive_sha256": "110587492fd4a772c3184c56d1f84d281e0aff20c7ea45c8bd11778b7a7a33f8",
    "version": "7.0", "build_type": "Release", "qt_major": 5,
    "install_mode": "runtime-bundle", "build_origin": "verified_prebuilt_runtime",
    "binary_sha256": hashlib.sha256(binary.read_bytes()).hexdigest(),
    "binary_path": str(binary), "entrypoint": "/opt/swe-gui/bin/qview",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "qt_version": "5.15.3",
    "qt_runtime_package_version": subprocess.check_output(
        ["dpkg-query", "-W", "-f=${Version}", "libqt5core5a"], text=True).strip(),
}
receipt.write_text(json.dumps(data, indent=2) + "\n")
receipt.chmod(0o644)
PY_RECEIPT
