#!/usr/bin/env bash
set -euo pipefail
app_root=/opt/swe-gui/apps/darktable
export DISPLAY="${DISPLAY:-:0}"
export LANG="${LANG:-en_US.UTF-8}"
export LD_LIBRARY_PATH="$app_root/lib:$app_root/lib/x86_64-linux-gnu${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "$app_root/bin/darktable" "$@"
