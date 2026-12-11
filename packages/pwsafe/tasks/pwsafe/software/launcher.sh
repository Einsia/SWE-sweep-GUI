#!/usr/bin/env bash
set -euo pipefail
app_root=/opt/swe-gui/apps/pwsafe
sample=/opt/swe-gui/materials/swe-sweep-gui-sample.psafe3
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export XDG_DATA_DIRS="$app_root/share:/usr/local/share:/usr/share"
if [[ "$#" -eq 0 && -s "$sample" ]]; then
  work="$HOME/work"
  install -d -m 0700 "$work"
  copy="$work/swe-sweep-gui-sample.psafe3"
  if [[ ! -e "$copy" ]]; then
    install -m 0600 "$sample" "$copy"
  fi
  exec "$app_root/bin/pwsafe" "$copy"
fi
exec "$app_root/bin/pwsafe" "$@"
