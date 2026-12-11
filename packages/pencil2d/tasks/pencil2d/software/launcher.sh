#!/usr/bin/env bash
set -Eeuo pipefail
cd /home/qa/work
exec /opt/swe-gui/apps/pencil2d/bin/pencil2d "$@"
