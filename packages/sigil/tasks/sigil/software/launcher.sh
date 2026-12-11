#!/usr/bin/env bash
set -Eeuo pipefail

app_root=/opt/swe-gui/apps/sigil
qt="$app_root/qt/6.7.2/gcc_64"
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LD_LIBRARY_PATH="$qt/lib:$app_root/lib/sigil${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export QT_PLUGIN_PATH="$qt/plugins"
export QT_QPA_PLATFORM=xcb
export QTWEBENGINEPROCESS_PATH="$qt/libexec/QtWebEngineProcess"
exec "$app_root/bin/sigil" "$@"
