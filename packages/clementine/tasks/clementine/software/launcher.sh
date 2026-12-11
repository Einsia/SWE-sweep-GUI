#!/usr/bin/env bash
set -euo pipefail

app_root=/opt/swe-gui/apps/clementine
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LANG="${LANG:-en_US.UTF-8}"
export LD_LIBRARY_PATH="$app_root/runtime/lib"
unset QT_PLUGIN_PATH QT_QPA_PLATFORM_PLUGIN_PATH
exec "$app_root/runtime/bin/clementine" "$@"
