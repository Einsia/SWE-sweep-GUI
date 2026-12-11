#!/usr/bin/env bash
set -Eeuo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-/home/qa/.Xauthority}"
export LIBGL_ALWAYS_SOFTWARE=1
exec /opt/swe-gui/apps/slicer/runtime/Slicer --no-splash "$@"
