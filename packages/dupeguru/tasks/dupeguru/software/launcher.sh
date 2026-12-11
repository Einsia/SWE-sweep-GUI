#!/usr/bin/env bash
set -Eeuo pipefail
app_root=/opt/swe-gui/apps/dupeguru
export PYTHONPATH="$app_root/runtime"
export QT_QPA_PLATFORM=xcb
exec "$app_root/venv/bin/python" "$app_root/run.py" "$@"
