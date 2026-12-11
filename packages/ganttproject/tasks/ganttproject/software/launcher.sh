#!/usr/bin/env bash
set -Eeuo pipefail
app_root=/opt/swe-gui/apps/ganttproject
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export JAVA_HOME="$app_root/jdk"
export PATH="$JAVA_HOME/bin:$PATH"
exec "$app_root/ganttproject" --java-home "$JAVA_HOME" "$@"
