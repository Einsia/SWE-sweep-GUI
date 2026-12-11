#!/usr/bin/env bash
set -euo pipefail

app_root=/opt/swe-gui/apps/sunflower
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export PYTHONPATH="$app_root/local/lib/python3.10/dist-packages${PYTHONPATH:+:$PYTHONPATH}"
export XDG_DATA_DIRS="$app_root/local/share:/usr/local/share:/usr/share"
exec /usr/bin/python3 "$app_root/local/bin/sunflower" "$@"
