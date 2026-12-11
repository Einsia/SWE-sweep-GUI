#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/sirikali
compiled_prefix=/opt/swe-gui/app
bin_root=/opt/swe-gui/bin
build_root=/var/lib/swe-gui/build/sirikali
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=8ad0e3aeefef23d334346d78470e5990f270ecdf396a5b56bebf850dcbebce85
binary_sha=56da2ce8d066b43851db38688e2db680d632ecb507ee9fd1196dcdf02c38e78c
source_commit=ef486c909da22b80048c0975b06b73611ebe5496

die() { printf 'SiriKali install: %s\n' "$*" >&2; exit 1; }
[[ "$(id -u)" == 0 ]] || die 'run as root'
[[ "$(uname -m)" == x86_64 ]] || die 'requires x86_64'
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || die 'requires Ubuntu 22.04'
[[ -f "$archive" ]] || die 'fixed runtime archive is missing'
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check - \
  || die 'fixed runtime archive differs from the published pinned build'

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"

# The selected build receipt used Ubuntu 22.04 Qt 5.15.3. The packages below
# supply its GUI libraries, wallet service and backends used by the QA cases.
ubuntu_sources=/opt/swe-gui/apt/sirikali-ubuntu.list
[[ -r /usr/share/keyrings/ubuntu-archive-keyring.gpg ]] \
  || die 'Ubuntu archive signing keyring is missing'
install -d -o root -g root -m 0755 /opt/swe-gui/apt
cat > "$ubuntu_sources" <<'APT'
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy-updates main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://security.ubuntu.com/ubuntu/ jammy-security main restricted universe multiverse
APT
apt_ubuntu() { apt-get -o "Dir::Etc::sourcelist=$ubuntu_sources" -o Dir::Etc::sourceparts=- "$@"; }
apt_ubuntu update -qq
DEBIAN_FRONTEND=noninteractive apt_ubuntu install -y --no-install-recommends \
  ca-certificates python3 libqt5core5a libqt5gui5 libqt5widgets5 \
  libqt5dbus5 libqt5network5 libqt5svg5 libqt5multimedia5 \
  libqt5x11extras5 libsecret-1-0 libpwquality1 libgcrypt20 libkf5wallet-bin \
  gocryptfs cryfs encfs sshfs fuse3
[[ "$(dpkg-query -W -f='${Version}' gocryptfs)" == 1.8.0-* ]] \
  || die 'gocryptfs version differs from the observed runtime'
[[ "$(dpkg-query -W -f='${Version}' cryfs)" == 0.10.2-* ]] \
  || die 'CryFS version differs from the observed runtime'

stage="$(mktemp -d "$build_root/install.XXXXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
tar -xzf "$archive" -C "$stage" opt/swe-gui/app
extracted="$stage/opt/swe-gui/app"
[[ -x "$extracted/bin/sirikali" ]] || die 'archive lacks SiriKali executable'
printf '%s  %s\n' "$binary_sha" "$extracted/bin/sirikali" | sha256sum --status --check - \
  || die 'archive binary differs from the pinned tested binary'
"$extracted/bin/sirikali" --help > "$build_root/version-help.txt"
grep -Fq 'Version  : 1.8.6 (Compiled with Qt 5.15.3)' "$build_root/version-help.txt" \
  || die 'runtime version or Qt build differs from the tested build'

cp -a "$extracted/." "$app_root/"
chmod -R a+rX "$app_root"
# The published binary was compiled with /opt/swe-gui/app as its resource
# prefix. Keep its translations and privileged helper reachable there.
[[ -f "$app_root/share/sirikali/translations/en_US.qm" ]] \
  || die 'archive lacks the compiled-prefix translation resources'
[[ -x "$app_root/bin/sirikali.pkexec" ]] \
  || die 'archive lacks the compiled-prefix privileged helper'
if [[ -L "$compiled_prefix" ]]; then
  [[ "$(readlink "$compiled_prefix")" == "$app_root" ]] \
    || die 'compiled-prefix link points to another installation'
elif [[ -e "$compiled_prefix" ]]; then
  die 'compiled-prefix path belongs to another installation'
else
  ln -s "$app_root" "$compiled_prefix"
fi
[[ -x "$compiled_prefix/bin/sirikali" \
   && -f "$compiled_prefix/share/sirikali/translations/en_US.qm" ]] \
  || die 'compiled-prefix compatibility path is incomplete'
printf '%s  %s\n' "$binary_sha" "$app_root/bin/sirikali" | sha256sum --status --check - \
  || die 'installed binary differs from the pinned tested binary'
install -m 0755 "$script_dir/launcher.sh" "$bin_root/sirikali"
ldd "$app_root/bin/sirikali" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  die "unresolved library; inspect $build_root/ldd.txt"
fi

python3 - "$app_root/install-receipt.json" "$app_root/bin/sirikali" "$archive_sha" "$source_commit" "$build_root/version-help.txt" <<'PY'
from datetime import datetime, timezone
from hashlib import sha256
import json
from pathlib import Path
import sys

receipt_path, binary_path = map(Path, sys.argv[1:3])
archive_sha, source_commit = sys.argv[3:5]
version_line = next(
    line for line in Path(sys.argv[5]).read_text(encoding="utf-8").splitlines()
    if line.startswith("Version  : ")
)
observed_version = version_line.partition(":")[2].strip()
receipt = {
    "app": "sirikali",
    "build_result": "success",
    "source_commit": source_commit,
    "version": observed_version,
    "runtime_archive_sha256": archive_sha,
    "binary_path": str(binary_path),
    "binary_sha256": sha256(binary_path.read_bytes()).hexdigest(),
    "backend_version_requirements": {"gocryptfs": "1.8.0", "cryfs": "0.10.2"},
    "installed_at_utc": datetime.now(timezone.utc).isoformat(),
}
receipt_path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
receipt_path.chmod(0o644)
PY
printf 'Installed pinned SiriKali %s\n' "$source_commit"
