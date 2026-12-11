#!/usr/bin/env bash
set -Eeuo pipefail

app_root=/opt/swe-gui/apps/diodon
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LD_LIBRARY_PATH="$app_root/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export GSETTINGS_SCHEMA_DIR="$app_root/share/glib-2.0/schemas"
export GI_TYPELIB_PATH="$app_root/lib/girepository-1.0${GI_TYPELIB_PATH:+:$GI_TYPELIB_PATH}"
export XDG_DATA_DIRS="$app_root/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"

exec "$app_root/bin/diodon" "$@"
