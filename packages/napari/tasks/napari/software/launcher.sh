#!/usr/bin/env bash
set -Eeuo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-/home/qa/.Xauthority}"
export QT_QPA_PLATFORM=xcb
export TZ=UTC
cd /home/qa/work
exec /opt/swe-gui/apps/napari/venv/bin/napari "$@"
