#!/usr/bin/env bash
set -Eeuo pipefail
app_root=/opt/swe-gui/apps/poedit
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LD_LIBRARY_PATH="$app_root/wx/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "$app_root/bin/poedit" "$@"
