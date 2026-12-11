#!/usr/bin/env bash
set -Eeuo pipefail
app_root=/opt/swe-gui/apps/gitcola
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export PYTHONPATH="$app_root/lib/python3.10/site-packages${PYTHONPATH:+:$PYTHONPATH}"
export QT_X11_NO_MITSHM=1
exec python3 "$app_root/bin/git-cola" "$@"
