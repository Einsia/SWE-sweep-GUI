#!/usr/bin/env bash
set -euo pipefail

export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export PULSE_SERVER="${PULSE_SERVER:-unix:/run/user/$(id -u)/pulse/native}"
export LANG=en_US.UTF-8
export TZ=UTC
export LMMS_DATA_DIR=/opt/swe-gui/app/share/lmms
exec /opt/swe-gui/apps/lmms/bin/lmms "$@"
