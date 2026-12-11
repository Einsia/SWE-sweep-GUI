#!/usr/bin/env bash
set -euo pipefail
app_root=/opt/swe-gui/apps/pgmodeler
qt_root="$app_root/qt/6.8.3/gcc_64"
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LD_LIBRARY_PATH="$qt_root/lib:$app_root/lib/pgmodeler${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export QT_PLUGIN_PATH="$qt_root/plugins"
export QT_QPA_PLATFORM_PLUGIN_PATH="$qt_root/plugins/platforms"
export QT_QPA_PLATFORM=xcb
if (($# == 0)); then
  exec "$app_root/bin/pgmodeler" "$app_root/samples/demo.dbm"
fi
exec "$app_root/bin/pgmodeler" "$@"
