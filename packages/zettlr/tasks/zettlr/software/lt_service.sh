#!/usr/bin/env bash
set -Eeuo pipefail

[[ "$(id -un)" == qa ]] || { echo 'Run this service as qa' >&2; exit 1; }
root=/opt/swe-gui/apps/zettlr
jre="$root/jre17"
lt="$root/languagetool"
[[ -x "$jre/bin/java" && -f "$lt/languagetool-server.jar" ]] || {
  echo 'Offline LanguageTool/JRE installation is incomplete' >&2; exit 1;
}

cd "$lt"
exec "$jre/bin/java" -Xmx4096m -Djava.awt.headless=true \
  -jar "$lt/languagetool-server.jar" --port 8081
