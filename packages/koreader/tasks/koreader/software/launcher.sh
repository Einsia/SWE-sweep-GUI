#!/usr/bin/env bash
set -Eeuo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export KO_MULTIUSER=1
exec /opt/swe-gui/apps/koreader/runtime/koreader.sh "$@"
