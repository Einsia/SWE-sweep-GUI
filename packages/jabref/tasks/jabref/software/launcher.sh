#!/usr/bin/env bash
set -Eeuo pipefail

app_root=/opt/swe-gui/apps/jabref/runtime
export JAVA_HOME="$app_root/jdk"
export PATH="$JAVA_HOME/bin:$PATH"
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"

if [[ "$#" -eq 0 ]]; then
  install -d -m 0755 "$HOME/work"
  if [[ ! -e "$HOME/work/garden.bib" ]]; then
    cp /opt/swe-gui/materials/jabref/garden.bib "$HOME/work/garden.bib"
  fi
  set -- "$HOME/work/garden.bib"
fi
exec "$app_root/bin/jabgui" "$@"
