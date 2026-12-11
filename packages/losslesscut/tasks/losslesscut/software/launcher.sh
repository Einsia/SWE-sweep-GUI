#!/usr/bin/env bash
set -Eeuo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
exec /opt/swe-gui/apps/losslesscut/runtime/losslesscut \
  --disable-gpu --http-api 8080 \
  --config-dir "$HOME/.config/swe-sweep-gui-losslesscut" \
  --settings-json '{"exportConfirmEnabled":false,"askBeforeClose":false,"enableAskForFileOpenAction":false,"language":"en","autoSaveProjectFile":false}' \
  "$@"
