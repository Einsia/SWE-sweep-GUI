#!/usr/bin/env bash
set -euo pipefail

app=/opt/swe-gui/apps/fsearch
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export XDG_DATA_DIRS="$app/share:/usr/local/share:/usr/share"
exec "$app/bin/fsearch" "$@"
