#!/usr/bin/env bash
set -euo pipefail

app_root=/opt/swe-gui/apps/gerbv
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LD_LIBRARY_PATH="$app_root/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "$app_root/bin/gerbv" "$@"
