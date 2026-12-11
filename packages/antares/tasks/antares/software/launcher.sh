#!/usr/bin/env bash
set -Eeuo pipefail
export NODE_ENV=production
export DISPLAY="${DISPLAY:-:0}"
exec /opt/swe-gui/apps/antares/antares --no-sandbox --disable-gpu "$@"
