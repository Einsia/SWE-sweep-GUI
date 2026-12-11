#!/usr/bin/env bash
set -euo pipefail

app_root=/opt/swe-gui/apps/gtkwave
export PATH="$app_root/bin:$PATH"
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LD_LIBRARY_PATH="$app_root/lib/x86_64-linux-gnu${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export GI_TYPELIB_PATH="$app_root/lib/x86_64-linux-gnu/girepository-1.0${GI_TYPELIB_PATH:+:$GI_TYPELIB_PATH}"
export XDG_DATA_DIRS="$app_root/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"

if (( $# == 0 )); then
  set -- /opt/swe-gui/materials/sample.vcd
fi
exec "$app_root/bin/gtkwave" "$@"
