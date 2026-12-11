#!/usr/bin/env bash
set -Eeuo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LD_LIBRARY_PATH="/opt/swe-gui/apps/gnumeric/lib:/opt/swe-gui/apps/gnumeric/lib/x86_64-linux-gnu:${LD_LIBRARY_PATH:-}"
exec /opt/swe-gui/apps/gnumeric/bin/gnumeric "$@"
