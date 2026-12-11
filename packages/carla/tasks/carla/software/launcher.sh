#!/usr/bin/env bash
set -euo pipefail

app_root=/opt/swe-gui/apps/carla
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LANG=en_US.UTF-8
export LD_LIBRARY_PATH="$app_root/lib/carla${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
install -d -m 0755 /home/qa/work /home/qa/output
python3 - <<'PY'
from PyQt5.QtCore import QSettings
settings = QSettings("falkTX", "Carla2")
settings.setValue("Engine/AudioDriver", "PulseAudio")
settings.sync()
if settings.status() != QSettings.NoError:
    raise SystemExit("Carla audio settings could not be saved")
PY
pulseaudio --start --exit-idle-time=-1 >/dev/null 2>&1 || true
pactl info >/dev/null
if [[ "$#" -eq 0 ]]; then
  cp /opt/swe-gui/materials/playback.carxp /home/qa/work/working.carxp
  exec "$app_root/bin/carla" /home/qa/work/working.carxp
fi
exec "$app_root/bin/carla" "$@"
