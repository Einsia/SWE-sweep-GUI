#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/catfish
app_root=/opt/swe-gui/apps/catfish
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
archive_sha=1d172d58ad32930233ddf23c9e691fb0e8f143b756496d457c7f80ade1847300
source_commit=aeddd23ba23923a99525039275c905fd2c246611

[[ "$(id -u)" == 0 ]] || { printf 'Catfish install requires root\n' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 && "$(uname -m)" == x86_64 ]] || {
  printf 'Catfish package requires Ubuntu 22.04 x86_64\n' >&2; exit 1;
}
[[ -f "$archive" ]] || { printf 'Pinned runtime archive missing\n' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root" /opt/swe-gui/manuals/catfish

export DEBIAN_FRONTEND=noninteractive
apt-get -o Dir::Etc::sourceparts=- update -qq
apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  dbus-user-session python3 python3-gi python3-dbus python3-pil python3-pexpect python3-xdg \
  gir1.2-gtk-3.0 libgtk-3-0 xfconf poppler-utils shared-mime-info \
  xdg-utils xdotool scrot xclip tesseract-ocr \
  plocate=1.1.15-1ubuntu2 thunar=4.16.10-1

# Preserve the desktop MIME associations used by the fixed-pin QA environment.
install -m 0644 "$script_dir/assets/spreadsheet-mime.xml" \
  /usr/share/mime/packages/swe-sweep-gui-catfish-spreadsheets.xml
(umask 022; update-mime-database /usr/share/mime)

# The archive is the published runtime from the confirmed fixed-commit build.
# Its entries are checked before unpacking so only the expected app subtree is installed.
python3 - "$archive" "$app_root" <<'PY'
from pathlib import Path
import shutil
import sys
import tarfile

archive, destination = Path(sys.argv[1]), Path(sys.argv[2])
prefix = "opt/swe-gui/app/"
with tarfile.open(archive, "r:gz") as source:
    members = source.getmembers()
    if not members or any(m.name.startswith("/") or ".." in Path(m.name).parts or
                          (not m.isdir() and not m.isfile()) for m in members):
        raise SystemExit("unsafe pinned runtime archive")
    files = [m for m in members if m.isfile() and m.name.startswith(prefix)]
    if not files or not any(m.name == prefix + "bin/catfish" for m in files):
        raise SystemExit("Catfish executable missing from pinned archive")
    for member in files:
        target = destination / member.name[len(prefix):]
        target.parent.mkdir(parents=True, exist_ok=True)
        with source.extractfile(member) as source_file, target.open("wb") as output:
            shutil.copyfileobj(source_file, output)
        target.chmod(member.mode & 0o755)
PY

# The pinned build resolves its UI data through this compiled-in prefix.
compat_root=/opt/swe-gui/app
if [[ -e "$compat_root" || -L "$compat_root" ]]; then
  [[ "$(readlink -f -- "$compat_root")" == "$app_root" ]] || {
    printf 'Pinned Catfish data prefix is occupied by another install\n' >&2; exit 1;
  }
else
  ln -s -- "$app_root" "$compat_root"
fi
[[ -f "$compat_root/share/catfish/ui/CatfishWindow.ui" ]] || {
  printf 'Pinned Catfish UI data is missing\n' >&2; exit 1;
}

install -m 0755 "$script_dir/launcher.sh" "$bin_root/catfish"
tar -xzf "$script_dir/manuals.tar.gz" -C /opt/swe-gui/manuals/catfish
chmod -R a+rX "$app_root" /opt/swe-gui/manuals/catfish

installed_version="$(dbus-run-session -- "$bin_root/catfish" --version | grep '^catfish ' | tail -1)"
[[ "$installed_version" == *"4.20.1-dev-UNKNOWN"* ]] || {
  printf 'Catfish version differs from confirmed build: %s\n' "$installed_version" >&2; exit 1;
}
sha256sum "$archive" > "$build_root/runtime-archive.sha256"
dpkg-query -W > "$build_root/packages.tsv"
python3 - "$app_root/install-receipt.json" "$source_commit" "$archive_sha" "$installed_version" \
  "$app_root/bin/catfish" "$bin_root/catfish" <<'PY'
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import sys

receipt, commit, archive_sha, version, executable, launcher = sys.argv[1:]
def digest(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()

data = {"app": "catfish", "status": "installed", "build_result": "success",
        "source_commit": commit, "source_archive_sha256": archive_sha,
        "version": version.strip(), "installed_at_utc": datetime.now(timezone.utc).isoformat(),
        "executable": executable, "executable_sha256": digest(executable),
        "launcher": launcher, "launcher_sha256": digest(launcher)}
Path(receipt).write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
PY
chmod 0644 "$app_root/install-receipt.json"
