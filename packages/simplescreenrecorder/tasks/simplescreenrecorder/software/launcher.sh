#!/usr/bin/env bash
set -Eeuo pipefail
export DISPLAY="${DISPLAY:-:0}"
export HOME="${HOME:-/home/qa}"
cd /home/qa/work
exec /opt/swe-gui/bin/simplescreenrecorder "$@"
