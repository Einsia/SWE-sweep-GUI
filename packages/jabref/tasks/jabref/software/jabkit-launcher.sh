#!/usr/bin/env bash
set -Eeuo pipefail

app_root=/opt/swe-gui/apps/jabref/runtime
export JAVA_HOME="$app_root/jdk"
export PATH="$JAVA_HOME/bin:$PATH"
exec "$app_root/jabkit/bin/jabkit" "$@"
