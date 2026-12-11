#!/usr/bin/env bash
set -euo pipefail

app_root=/opt/swe-gui/apps/engrampa
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export XDG_DATA_DIRS="$app_root/share:/usr/local/share:/usr/share"
if [[ -d "$app_root/share/glib-2.0/schemas" ]]; then
  export GSETTINGS_SCHEMA_DIR="$app_root/share/glib-2.0/schemas"
fi
exec "$app_root/bin/engrampa" "$@"
