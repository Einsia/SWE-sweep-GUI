#!/usr/bin/env bash
set -Eeuo pipefail
export QT_QPA_PLATFORM=xcb
app=/opt/swe-gui/apps/novelwriter/venv/bin/novelwriter
[[ -x "$app" ]] || { printf 'novelWriter is not installed\n' >&2; exit 1; }
mkdir -p /home/qa/work/novelwriter
exec "$app" --config=/home/qa/work/novelwriter "$@"
