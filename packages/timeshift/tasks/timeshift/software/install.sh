#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/timeshift
build_root=/var/lib/swe-gui/build/timeshift
device_root=/var/lib/swe-gui/timeshift
archive="$script_dir/assets/public-runtime-bundle.tar.gz"
pin=b6060bf9b05604231417381477b39c423395bbb2
archive_sha=d059658c2b79b21f99621ec218ed836f8b0bf3ac9ffa66f184b4478c29e87c27
cli_sha=06fdc3359132c9a04c26d6b42d2d84a655800f11bf7eabf7984cb0c78d8bacd1
gui_sha=f7737e4a4ec7146a691f9b43fa06d19d9f8560badfc20ab5b00111c510c29119

die() { printf 'Timeshift install: %s\n' "$*" >&2; exit 1; }
[[ "$(id -u)" -eq 0 ]] || die 'run as root'
[[ "$(uname -m)" == x86_64 ]] || die 'requires x86_64'
# shellcheck disable=SC1091
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || die 'requires Ubuntu 22.04'
[[ -f "$archive" ]] || die 'fixed runtime archive missing'
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check - || die 'runtime archive hash mismatch'

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" /opt/swe-gui/bin "$device_root"
work="$(mktemp -d "$build_root/stage.XXXXXXXX")"
tar -xzf "$archive" -C "$work"
[[ -x "$work/opt/swe-gui/app/bin/timeshift" && -x "$work/opt/swe-gui/app/bin/timeshift-gtk" ]] || die 'runtime archive missing binaries'
printf '%s  %s\n' "$cli_sha" "$work/opt/swe-gui/app/bin/timeshift" | sha256sum --status --check - || die 'CLI binary mismatch'
printf '%s  %s\n' "$gui_sha" "$work/opt/swe-gui/app/bin/timeshift-gtk" | sha256sum --status --check - || die 'GUI binary mismatch'

[[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
/opt/swe-gui/bin/apt-build update -qq
DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  rsync cron psmisc btrfs-progs e2fsprogs util-linux sudo \
  libgtk-3-0 libgee-0.8-2 libjson-glib-1.0-0 libvte-2.91-0 libxapp1 locales
/usr/sbin/locale-gen ru_RU.UTF-8 zh_CN.UTF-8
cp -a "$work/opt/swe-gui/app/." "$app_root/"
chmod -R a+rX "$app_root"
install -o root -g root -m 0755 "$script_dir/root-launch.sh" "$app_root/root-launch.sh"
install -o root -g root -m 0755 "$script_dir/cli-launch.sh" "$app_root/cli-launch.sh"
install -o root -g root -m 0755 "$script_dir/launcher.sh" /opt/swe-gui/bin/timeshift
install -o root -g root -m 0755 "$script_dir/timeshift-cli" /opt/swe-gui/bin/timeshift-cli
printf '%s  %s\n' "$cli_sha" "$app_root/bin/timeshift" | sha256sum --status --check - || die 'installed CLI differs'
printf '%s  %s\n' "$gui_sha" "$app_root/bin/timeshift-gtk" | sha256sum --status --check - || die 'installed GUI differs'
ldd "$app_root/bin/timeshift-gtk" > "$build_root/ldd-gui.txt"
! grep -q 'not found' "$build_root/ldd-gui.txt" || die 'GUI shared library missing'

cat > /etc/sudoers.d/swe-sweep-gui-timeshift <<'SUDOERS'
Defaults!/opt/swe-gui/apps/timeshift/root-launch.sh env_keep += "DISPLAY XAUTHORITY LANG LANGUAGE LC_ALL LC_MESSAGES"
Defaults!/opt/swe-gui/apps/timeshift/root-launch.sh !use_pty
Defaults!/opt/swe-gui/apps/timeshift/cli-launch.sh !use_pty
qa ALL=(root) NOPASSWD: /opt/swe-gui/apps/timeshift/root-launch.sh ""
qa ALL=(root) NOPASSWD: /opt/swe-gui/apps/timeshift/cli-launch.sh *
SUDOERS
chmod 0440 /etc/sudoers.d/swe-sweep-gui-timeshift
visudo -cf /etc/sudoers.d/swe-sweep-gui-timeshift

if [[ ! -f "$device_root/snapshots.img" ]]; then
  truncate -s 4G "$device_root/snapshots.img"
  device="$(losetup --find --show "$device_root/snapshots.img")"
  [[ "$device" =~ ^/dev/loop[0-9]+$ ]] || die 'invalid loop device'
  mkfs.ext4 -q -F -L qa-timeshift "$device"
else
  device="$(losetup --associated "$device_root/snapshots.img" --noheadings --output NAME | head -1 | tr -d '[:space:]')"
  if [[ -z "$device" ]]; then device="$(losetup --find --show "$device_root/snapshots.img")"; fi
fi
[[ "$device" =~ ^/dev/loop[0-9]+$ ]] || die 'loop device unavailable'
printf '%s\n' "$device" > "$device_root/loop-device"
uuid="$(blkid -s UUID -o value "$device")"
[[ -n "$uuid" ]] || die 'snapshot filesystem UUID unavailable'
printf '%s\n' "$uuid" > "$device_root/snapshot-uuid"
install -o root -g root -m 0755 "$script_dir/ensure-device.sh" "$app_root/ensure-device.sh"
install -o root -g root -m 0644 "$script_dir/loop-device.service" /etc/systemd/system/swe-sweep-gui-timeshift-loop.service
systemctl daemon-reload
systemctl enable --now swe-sweep-gui-timeshift-loop.service
install -d -m 0755 /etc/timeshift
install -m 0644 "$script_dir/assets/garden.conf" /etc/swe-sweep-gui-garden.conf
python3 - "$uuid" <<'CONFIG'
import json
from pathlib import Path
import sys
config = {'backup_device_uuid': sys.argv[1], 'btrfs_mode': 'false',
          'stop_cron_emails': 'true', 'schedule_monthly': 'false',
          'schedule_weekly': 'false', 'schedule_daily': 'false',
          'schedule_hourly': 'false', 'schedule_boot': 'false',
          'exclude': ['+ /etc/', '+ /etc/swe-sweep-gui-garden.conf', '/**'], 'exclude-apps': []}
Path('/etc/timeshift/timeshift.json').write_text(json.dumps(config, indent=2) + '\n')
CONFIG
timeout 180 "$app_root/bin/timeshift" --create --snapshot-device "$device" --rsync \
  --comments GardenSnapshot --tags O --yes > "$build_root/baseline-snapshot.log" 2>&1 \
  || die "baseline snapshot failed; see $build_root/baseline-snapshot.log"

python3 - "$app_root/install-receipt.json" "$pin" "$archive_sha" "$cli_sha" "$gui_sha" <<'RECEIPT'
import datetime
import json
from pathlib import Path
import sys
path, pin, archive, cli, gui = sys.argv[1:]
receipt = {'app': 'timeshift', 'build_result': 'success', 'source_commit': pin,
           'version': '26.09.0', 'runtime_archive_sha256': archive,
           'timeshift_sha256': cli, 'timeshift_gtk_sha256': gui,
           'installed_at_utc': datetime.datetime.now(datetime.timezone.utc).isoformat()}
Path(path).write_text(json.dumps(receipt, indent=2) + '\n')
RECEIPT
chmod 0644 "$app_root/install-receipt.json"
rm -rf -- "$work"
