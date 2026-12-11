#!/usr/bin/env bash
set -euo pipefail
export DISPLAY=${DISPLAY:-:0}
export XAUTHORITY=${XAUTHORITY:-/home/qa/.Xauthority}
export TZ=UTC
export LD_LIBRARY_PATH="/opt/swe-gui/apps/wxmaxima/wx/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec /opt/swe-gui/apps/wxmaxima/bin/wxmaxima "$@"
