#!/usr/bin/env bash
set -euo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LANG="${LANG:-en_US.UTF-8}"
if [[ "$#" -eq 0 ]]; then
  exec /opt/swe-gui/apps/qview/bin/qview /home/qa/work/colors.png
fi
exec /opt/swe-gui/apps/qview/bin/qview "$@"
