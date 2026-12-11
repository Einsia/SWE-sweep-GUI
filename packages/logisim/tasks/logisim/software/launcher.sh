#!/usr/bin/env bash
set -Eeuo pipefail

export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
exec /usr/lib/jvm/java-21-openjdk-amd64/bin/java -Xmx2g -jar \
  /opt/swe-gui/apps/logisim/lib/logisim-evolution.jar --no-splash "$@"
