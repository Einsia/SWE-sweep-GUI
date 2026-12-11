#!/usr/bin/env bash
set -euo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
exec /opt/swe-gui/apps/gimagereader/bin/gimagereader-qt5 "$@"
