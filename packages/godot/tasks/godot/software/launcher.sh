#!/usr/bin/env bash
set -euo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
if [[ $# -eq 0 ]]; then
  exec /opt/swe-gui/apps/godot/godot --path /home/qa/work/godot-sample --rendering-method gl_compatibility --editor --scene res://Main.tscn
fi
exec /opt/swe-gui/apps/godot/godot --rendering-method gl_compatibility "$@"
