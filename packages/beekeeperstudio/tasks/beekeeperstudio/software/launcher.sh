#!/usr/bin/env bash
set -Eeuo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
exec /opt/swe-gui/apps/beekeeperstudio/runtime/beekeeper-studio \
  --no-sandbox --disable-gpu /home/qa/work/sample.sqlite "$@"
