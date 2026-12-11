#!/usr/bin/env bash
set -Eeuo pipefail
runtime_root=/opt/swe-gui/app
export PYTHONPATH="$runtime_root/runtime/common"
export QT_QPA_PLATFORM=xcb
exec "$runtime_root/venv/bin/python" "$runtime_root/runtime/common/backintime.py" \
  --config "$HOME/.config/backintime/config" "$@"
