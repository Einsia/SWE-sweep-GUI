#!/usr/bin/env bash
set -Eeuo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
exec sudo -n -- /opt/swe-gui/apps/timeshift/root-launch.sh "$@"
