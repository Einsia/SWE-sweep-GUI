#!/usr/bin/env bash
set -euo pipefail

export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export OPENMODELICAHOME=/opt/swe-gui/app
export PATH="/opt/swe-gui/app/bin:$PATH"
export LD_LIBRARY_PATH="/opt/swe-gui/app/lib/x86_64-linux-gnu/omc${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

cd /home/qa/work
exec /opt/swe-gui/app/bin/OMEdit "$@"
