#!/usr/bin/env bash
set -Eeuo pipefail
export DISPLAY="${DISPLAY:-:0}"
exec /opt/swe-gui/apps/appflowy/runtime/AppFlowy "$@"
