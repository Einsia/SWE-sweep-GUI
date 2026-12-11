#!/usr/bin/env bash
set -Eeuo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
exec /usr/lib/jvm/java-8-openjdk-amd64/bin/java -Xmx2g -jar \
  /opt/swe-gui/apps/imagej/lib/ij.jar "$@"
