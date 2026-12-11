#!/usr/bin/env bash
set -euo pipefail

software_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
archive="$software_dir/assets/public-runtime-bundle.tar.gz"
expected=94fedd4c3eb8556c548e74f9f74dc73a5114766c8e055c8d60a1ebc2b1459043
printf '%s  %s\n' "$expected" "$archive" | sha256sum --check --status
enabled_archive="$software_dir/assets/observed-enabled-bundle.tar.gz"
enabled_expected=b7bb51dc233b5718d5baef8cd28b454501fe30904c7fec0d9af69e8f37d09481
printf '%s  %s\n' "$enabled_expected" "$enabled_archive" | sha256sum --check --status

test -r /usr/share/keyrings/ubuntu-archive-keyring.gpg
install -d -m 0755 /opt/swe-gui/apt
ubuntu_sources=/opt/swe-gui/apt/muse-ubuntu.list
cat > "$ubuntu_sources" <<'APT'
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy-updates main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://security.ubuntu.com/ubuntu/ jammy-security main restricted universe multiverse
APT
apt_ubuntu() { apt-get -o "Dir::Etc::sourcelist=$ubuntu_sources" -o Dir::Etc::sourceparts=- "$@"; }
apt_ubuntu update
DEBIAN_FRONTEND=noninteractive apt_ubuntu install -y --no-install-recommends \
  libqt5widgets5 libqt5svg5 libqt5xml5 libasound2 libjack-jackd2-0 jackd2 \
  libsndfile1 libsamplerate0 libglu1-mesa libpulse0 libx11-6 xdotool \
  libfluidsynth3 liblilv-0-0 libserd-0-0 libgtk2.0-0 \
  libgtkmm-2.4-1v5 libfreetype6 libgl1

test -c /dev/rtc
chmod o+r /dev/rtc
rtc_limit=/sys/class/rtc/rtc0/max_user_freq
if [[ -f "$rtc_limit" ]] && (( $(<"$rtc_limit") < 1024 )); then
  printf '1024\n' > "$rtc_limit"
fi
runuser -u qa -- test -r /dev/rtc

install -d -m 0700 /var/lib/swe-gui/build/muse
install -d -m 0755 /opt/swe-gui/apps/muse /opt/swe-gui/bin /opt/swe-gui/optional
tar -xzf "$archive" -C /opt/swe-gui/apps/muse --strip-components=3 --no-same-owner
tar -xzf "$enabled_archive" -C /opt/swe-gui/optional --no-same-owner
test -x /opt/swe-gui/apps/muse/bin/muse4
test -x /opt/swe-gui/optional/lv2-host/bin/muse4
printf '%s  %s\n' \
  dff895e6dfc48d099c7a43062ac997565ad961f7d92bc6e7616f2a63859d68ef \
  /opt/swe-gui/optional/fluid-build/synti/fluidsynth/fluid_synth.so | sha256sum --check --status
printf '%s  %s\n' \
  22c6b64643d911ecc91729c775d18ba0a3cadcbc349b95e3205da2ab0d62999e \
  /opt/swe-gui/optional/lv2-host/bin/muse4 | sha256sum --check --status
printf '%s  %s\n' \
  20c7232526647442a8c1f087386d07184a6071f4868b5f2c715ef8c8a8739331 \
  /opt/swe-gui/optional/vitalium/lib/lv2/vitalium.lv2/vitalium-lv2.so | sha256sum --check --status
enabled_host=/opt/swe-gui/optional/lv2-host
enabled_root=/opt/swe-gui/optional/lv2-root
install -d -m 0755 "$enabled_root/opt/swe-gui"
if [[ -e "$enabled_root/opt/swe-gui/app" || -L "$enabled_root/opt/swe-gui/app" ]]; then
  test "$(readlink -f "$enabled_root/opt/swe-gui/app")" = "$enabled_host"
else
  ln -s "$enabled_host" "$enabled_root/opt/swe-gui/app"
fi
test -x "$enabled_root/opt/swe-gui/app/bin/muse_plugin_scan"
test -d "$enabled_root/opt/swe-gui/app/lib/muse-4.3"
test -d "$enabled_root/opt/swe-gui/app/share/muse-4.3"
if [[ -e /opt/swe-gui/app || -L /opt/swe-gui/app ]]; then
  test "$(readlink -f /opt/swe-gui/app)" = /opt/swe-gui/apps/muse
else
  ln -s /opt/swe-gui/apps/muse /opt/swe-gui/app
fi
install -m 0755 "$software_dir/launcher.sh" /opt/swe-gui/apps/muse/launcher.sh
ln -sfn /opt/swe-gui/apps/muse/launcher.sh /opt/swe-gui/bin/muse

python3 - <<'PY'
import json
from pathlib import Path

receipt = {
    "app": "muse",
    "build_result": "success",
    "source_commit": "8d1030d2fe2c57eae4d6316e79d86d4a147778e6",
    "version": "4.3.0",
    "build_attempt": "bundled build",
    "runtime_archive_sha256": "94fedd4c3eb8556c548e74f9f74dc73a5114766c8e055c8d60a1ebc2b1459043",
    "runtime_origin": "public-runtime-bundle from selected fixed-pin build receipt",
    "observed_enabled_archive_sha256": "b7bb51dc233b5718d5baef8cd28b454501fe30904c7fec0d9af69e8f37d09481",
    "observed_enabled_origin": "task-owned same-pin FluidSynth and LV2/GTK2 build stages plus Vitalium LV2/X11UI",
}
Path('/opt/swe-gui/apps/muse/install-receipt.json').write_text(
    json.dumps(receipt, indent=2) + '\n', encoding='utf-8')
PY
