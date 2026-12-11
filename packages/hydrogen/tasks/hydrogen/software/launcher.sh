#!/usr/bin/env bash
set -Eeuo pipefail

app_root=/opt/swe-gui/apps/hydrogen
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LANG=en_US.UTF-8 TZ=UTC
export LD_LIBRARY_PATH="$app_root/lib:$app_root/lib/x86_64-linux-gnu:$app_root/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

default_prefs="$app_root/share/hydrogen/data/hydrogen.default.conf"
user_prefs="$HOME/.hydrogen/hydrogen.conf"
if [[ ! -e "$user_prefs" ]]; then
  install -d "$(dirname "$user_prefs")"
  python3 - "$default_prefs" "$user_prefs" <<'PY'
from pathlib import Path
import sys
source, target = map(Path, sys.argv[1:])
data = source.read_bytes()
old = b'<showDevelWarning>true</showDevelWarning>'
if data.count(old) != 1:
    raise SystemExit('unexpected frozen preferences')
target.write_bytes(data.replace(old, b'<showDevelWarning>false</showDevelWarning>'))
PY
fi

if command -v pactl >/dev/null && ! pactl info >/dev/null 2>&1; then
  pulseaudio --start --exit-idle-time=-1
fi
if command -v pactl >/dev/null; then
  pactl load-module module-null-sink sink_name=qa_hydrogen sink_properties=device.description=QA-Hydrogen >/dev/null 2>&1 || true
  export PULSE_SINK=qa_hydrogen
fi
exec "$app_root/bin/hydrogen" --nosplash --driver=PulseAudio --song "$app_root/share/hydrogen/data/demo_songs/GM_kit_demo1.h2song" "$@"
