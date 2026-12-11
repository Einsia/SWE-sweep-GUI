#!/usr/bin/env bash
set -euo pipefail

app_root=/opt/swe-gui/apps/meshlab
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LIBGL_ALWAYS_SOFTWARE=1
export QT_X11_NO_MITSHM=1
export LD_LIBRARY_PATH="$app_root/lib/meshlab${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "$app_root/bin/meshlab" "$@"
