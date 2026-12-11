#!/usr/bin/env bash
set -Eeuo pipefail
app=/opt/swe-gui/apps/marktext
if (( $# == 0 )); then
  install -d -m 0755 /home/qa/work
  if [[ ! -e /home/qa/work/sample.md ]]; then
    cp "$app/materials/sample.md" /home/qa/work/sample.md
  fi
  set -- /home/qa/work/sample.md
fi
exec "$app/runtime/marktext" "$@"
