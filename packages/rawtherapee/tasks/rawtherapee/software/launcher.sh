#!/usr/bin/env bash
set -euo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LANG="${LANG:-en_US.UTF-8}"
export XDG_DATA_DIRS="/opt/swe-gui/apps/rawtherapee/share/rawtherapee/icons:/opt/swe-gui/apps/rawtherapee/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
exec /opt/swe-gui/apps/rawtherapee/bin/rawtherapee "$@"
