#!/usr/bin/env bash
set -euo pipefail

app_root=/opt/swe-gui/apps/thunar
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LD_LIBRARY_PATH="$app_root/lib:$app_root/deps/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export XDG_DATA_DIRS="$app_root/share:$app_root/deps/share:/usr/local/share:/usr/share"
export GSETTINGS_SCHEMA_DIR="$app_root/share/glib-2.0/schemas"
export G_SLICE=always-malloc
exec "$app_root/bin/thunar" "$@"
