#!/usr/bin/env bash
set -Eeuo pipefail
app_root=/opt/swe-gui/apps/mypaint/runtime
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LD_LIBRARY_PATH="$app_root/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec /usr/bin/python3 "$app_root/bin/mypaint" "$@"
