#!/usr/bin/env bash
set -euo pipefail

app_root=/opt/swe-gui/apps/catfish
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export PYTHONPATH="$app_root/lib/python3/dist-packages${PYTHONPATH:+:$PYTHONPATH}"
export XDG_DATA_DIRS="$app_root/share:/usr/local/share:/usr/share"
exec "$app_root/bin/catfish" "$@"
