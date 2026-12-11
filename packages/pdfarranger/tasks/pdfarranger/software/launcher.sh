#!/usr/bin/env bash
set -Eeuo pipefail
app_root=/opt/swe-gui/apps/pdfarranger
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export PYTHONPATH="$app_root/optional${PYTHONPATH:+:$PYTHONPATH}"
if [[ $# == 0 ]]; then
  exec "$app_root/venv/bin/pdfarranger" "$app_root/project.pdf"
fi
exec "$app_root/venv/bin/pdfarranger" "$@"
