#!/usr/bin/env bash
set -Eeuo pipefail
app_root=/opt/swe-gui/apps/xarchiver
export XDG_DATA_DIRS="$app_root/share:/usr/local/share:/usr/share"
exec "$app_root/bin/xarchiver" "$@"
