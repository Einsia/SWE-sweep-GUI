#!/usr/bin/env bash
set -Eeuo pipefail

app_root=/opt/swe-gui/apps/nemo
export DISPLAY="${DISPLAY:-:0}"
python_version="$(python3 -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')"
export PYTHONPATH="$app_root/local/lib/python$python_version/dist-packages:$app_root/lib/python$python_version/dist-packages:$app_root/lib/python3/dist-packages:$app_root/lib/python3/site-packages:$app_root/lib/python3.10/site-packages:${PYTHONPATH:-}"
export XDG_DATA_DIRS="$app_root/share:/usr/local/share:/usr/share"
export GI_TYPELIB_PATH="$app_root/lib/x86_64-linux-gnu/girepository-1.0:${GI_TYPELIB_PATH:-}"
export GSETTINGS_SCHEMA_DIR="$app_root/share/glib-2.0/schemas"
export LD_LIBRARY_PATH="$app_root/lib:$app_root/lib/x86_64-linux-gnu:${LD_LIBRARY_PATH:-}"
exec "$app_root/bin/nemo" "$@"
