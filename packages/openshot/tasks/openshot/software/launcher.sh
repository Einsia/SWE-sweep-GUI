#!/usr/bin/env bash
set -Eeuo pipefail
app_root=/opt/swe-gui/apps/openshot
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LD_LIBRARY_PATH="$app_root/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export PYTHONPATH="$app_root/openshot_qt:$app_root/lib/python3.10/dist-packages${PYTHONPATH:+:$PYTHONPATH}"
export OPENSHOT_QT_API=pyqt5
export QTWEBENGINE_CHROMIUM_FLAGS='--disable-gpu'
cd "$app_root/openshot_qt"
exec /usr/bin/python3 launch.py "$@"
