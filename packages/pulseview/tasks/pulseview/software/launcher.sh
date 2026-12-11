#!/usr/bin/env bash
set -euo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export TZ="${TZ:-UTC}"
if (( $# == 0 )); then
  exec /opt/swe-gui/apps/pulseview/bin/pulseview -c -i /opt/swe-gui/materials/pulseview/sample.vcd -I vcd
fi
exec /opt/swe-gui/apps/pulseview/bin/pulseview "$@"
