#!/usr/bin/env bash
set -euo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export QT_X11_NO_MITSHM=1
exec /opt/swe-gui/apps/copyq/bin/copyq "$@"
