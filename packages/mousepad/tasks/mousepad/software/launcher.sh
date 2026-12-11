#!/usr/bin/env bash
set -Eeuo pipefail

app_root=/opt/swe-gui/apps/mousepad
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LD_LIBRARY_PATH="$app_root/lib/x86_64-linux-gnu${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export XDG_DATA_DIRS="$app_root/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
exec "$app_root/bin/mousepad" --disable-server "$@"
