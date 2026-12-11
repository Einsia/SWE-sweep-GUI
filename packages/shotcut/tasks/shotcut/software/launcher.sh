#!/usr/bin/env bash
set -euo pipefail
app=/opt/swe-gui/apps/shotcut/runtime
qt="$app/qt/6.7.2/gcc_64"
export DISPLAY="${DISPLAY:-:0}" XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LANG=en_US.UTF-8 TZ=UTC
export LD_LIBRARY_PATH="$app/lib:$qt/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export QT_PLUGIN_PATH="$qt/plugins" QT_QPA_PLATFORM_PLUGIN_PATH="$qt/plugins/platforms"
export QML2_IMPORT_PATH="$qt/qml" QML_IMPORT_PATH="$qt/qml"
export MLT_REPOSITORY="$app/lib/mlt-7" MLT_DATA="$app/share/mlt-7"
export LIBGL_ALWAYS_SOFTWARE=1 QT_OPENGL=software
exec "$app/bin/shotcut" --noupgrade --appdata /home/qa/.shotcut-qa "$@"
