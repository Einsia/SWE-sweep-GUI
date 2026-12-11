#!/usr/bin/env bash
set -euo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LANG="${LANG:-en_US.UTF-8}"
exec /opt/swe-gui/apps/libresprite/runtime/bin/libresprite "$@"
