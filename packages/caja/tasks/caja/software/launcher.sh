#!/usr/bin/env bash
set -euo pipefail

app_root=/opt/swe-gui/apps/caja
export DISPLAY="${DISPLAY:-:0}"
export XDG_DATA_DIRS="$app_root/share:/usr/local/share:/usr/share"
export GI_TYPELIB_PATH="$app_root/lib/girepository-1.0:${GI_TYPELIB_PATH:-}"
export LD_LIBRARY_PATH="$app_root/lib:${LD_LIBRARY_PATH:-}"
export GSETTINGS_SCHEMA_DIR="$app_root/share/glib-2.0/schemas"

if (($# == 0)); then
  mkdir -p /home/qa/work
  set -- /home/qa/work
fi
exec "$app_root/bin/caja" "$@"
