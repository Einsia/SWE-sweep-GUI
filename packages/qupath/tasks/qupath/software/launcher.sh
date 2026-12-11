#!/usr/bin/env bash
set -Eeuo pipefail

app_root=/opt/swe-gui/apps/qupath
export JAVA_HOME="$app_root/jdk"
export PATH="$JAVA_HOME/bin:$PATH"
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"

if [[ "$#" -eq 0 ]]; then
  exec "$app_root/runtime/bin/QuPath" --quiet --image "$app_root/colors.png"
fi
exec "$app_root/runtime/bin/QuPath" "$@"
