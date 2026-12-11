#!/usr/bin/env bash
set -euo pipefail

export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export QT_X11_NO_MITSHM=1
export XDG_DATA_DIRS="/opt/swe-gui/apps/qdirstat/share:/usr/local/share:/usr/share${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"

if [[ "$#" -eq 0 ]]; then
  exec /opt/swe-gui/apps/qdirstat/bin/qdirstat /home/qa/work
fi
exec /opt/swe-gui/apps/qdirstat/bin/qdirstat "$@"
