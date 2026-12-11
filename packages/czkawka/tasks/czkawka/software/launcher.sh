#!/usr/bin/env bash
set -euo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LANG=C.UTF-8
export GTK_A11Y=atspi
exec /opt/swe-gui/apps/czkawka/czkawka_gui "$@"
