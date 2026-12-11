#!/usr/bin/env bash
set -Eeuo pipefail

app_root=/opt/swe-gui/apps/scribus
qt="$app_root/qt/6.7.2/gcc_64"
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LD_LIBRARY_PATH="$app_root/deps/lib:$qt/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export QT_PLUGIN_PATH="$qt/plugins"
export QT_QPA_PLATFORM_PLUGIN_PATH="$qt/plugins/platforms"
export QT_QPA_PLATFORM=xcb
export QT_XCB_GL_INTEGRATION=none
export QT_QUICK_BACKEND=software
prefs="$HOME/.config/swe-sweep-gui-scribus"
mkdir -p "$prefs"
exec "$app_root/bin/scribus" --no-splash --prefs "$prefs" "$@"
