#!/usr/bin/env bash
set -Eeuo pipefail
app=/opt/swe-gui/apps/sasview
export PYTHONPATH="$app/runtime" QT_QPA_PLATFORM=xcb SAS_OPENCL=none MPLBACKEND=QtAgg
exec "$app/venv/bin/python" -m sas "$@"
