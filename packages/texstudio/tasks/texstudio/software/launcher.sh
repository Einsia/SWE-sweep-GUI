#!/usr/bin/env bash
set -Eeuo pipefail
export DISPLAY="${DISPLAY:-:0}"
export HOME="${HOME:-/home/qa}"
mkdir -p "$HOME/work"
cd "$HOME/work"
exec /opt/swe-gui/apps/texstudio/bin/texstudio "$@"
