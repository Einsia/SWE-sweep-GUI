#!/usr/bin/env bash
set -Eeuo pipefail
prefix=/opt/swe-gui/app
export XDG_DATA_DIRS="$prefix/share:$prefix/deps/share:/usr/local/share:/usr/share"
export LD_LIBRARY_PATH="$prefix/lib:$prefix/deps/lib:${LD_LIBRARY_PATH:-}"
export GSETTINGS_SCHEMA_DIR="$prefix/share/glib-2.0/schemas"
export GI_TYPELIB_PATH="$prefix/lib/x86_64-linux-gnu/girepository-1.0:${GI_TYPELIB_PATH:-}"
exec "$prefix/bin/xfce4-taskmanager" "$@"
