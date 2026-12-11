#!/usr/bin/env bash
set -euo pipefail

export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export ZETTLR_DISABLE_UPDATE_CHECK=1
exec /opt/swe-gui/apps/zettlr/runtime/Zettlr "$@"
