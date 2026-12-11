#!/usr/bin/env bash
set -euo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LD_LIBRARY_PATH="/opt/swe-gui/apps/nomacs/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec /opt/swe-gui/apps/nomacs/bin/nomacs "$@"
