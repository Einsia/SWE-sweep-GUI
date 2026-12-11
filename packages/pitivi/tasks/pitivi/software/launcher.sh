#!/usr/bin/env bash
set -Eeuo pipefail
app_root=/opt/swe-gui/apps/pitivi
export XDG_DATA_DIRS="$app_root/share:/usr/local/share:/usr/share"
export PYTHONPATH="$app_root/lib/pitivi/python${PYTHONPATH:+:$PYTHONPATH}"
exec /usr/bin/python3 "$app_root/bin/pitivi" "$@"
