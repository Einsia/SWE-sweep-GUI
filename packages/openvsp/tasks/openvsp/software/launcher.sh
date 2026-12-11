#!/usr/bin/env bash
set -Eeuo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-/home/qa/.Xauthority}"
cd /opt/swe-gui/apps/openvsp/runtime
exec ./vsp "$@"
