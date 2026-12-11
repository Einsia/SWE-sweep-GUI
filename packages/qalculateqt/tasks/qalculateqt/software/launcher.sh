#!/usr/bin/env bash
set -Eeuo pipefail
app_root=/opt/swe-gui/apps/qalculateqt
export LD_LIBRARY_PATH="$app_root/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export XDG_DATA_DIRS="$app_root/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
exec "$app_root/bin/qalculate-qt" "$@"
