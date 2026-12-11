#!/usr/bin/env bash
set -Eeuo pipefail

app_root=/opt/swe-gui/apps/doublecmd
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
mkdir -p "$HOME/work" "$HOME/.config/doublecmd-swe-sweep-gui"
cd "$app_root"
exec "$app_root/doublecmd" --no-splash --config-dir="$HOME/.config/doublecmd-swe-sweep-gui" \
  -L "$HOME/work" -R "$HOME/work" -P L "$@"
