#!/usr/bin/env bash
set -Eeuo pipefail

app_root=/opt/swe-gui/apps/natron
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LD_LIBRARY_PATH="$app_root/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export XDG_DATA_DIRS="$app_root/share:/usr/local/share:/usr/share"
export OFX_PLUGIN_PATH="$app_root/Plugins/OFX"
export OCIO="$app_root/share/raw.ocio"
python3 - <<'PREFERENCE'
from PySide2.QtCore import QSettings

settings = QSettings("INRIA", "Natron")
settings.setValue("checkForUpdates", False)
settings.setValue("startupCheckOCIO", False)
settings.sync()
if settings.status() != QSettings.NoError:
    raise SystemExit("Natron startup preferences could not be saved")
PREFERENCE
exec "$app_root/bin/Natron" "$@"
