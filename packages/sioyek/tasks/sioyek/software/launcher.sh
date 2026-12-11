#!/usr/bin/env bash
set -euo pipefail

app_root=/opt/swe-gui/apps/sioyek
qt_root="$app_root/qt/6.7.2/gcc_64"

export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LD_LIBRARY_PATH="$qt_root/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export QT_PLUGIN_PATH="$qt_root/plugins"
export QT_QPA_PLATFORM_PLUGIN_PATH="$qt_root/plugins/platforms"

exec "$app_root/runtime/sioyek" "$@"
