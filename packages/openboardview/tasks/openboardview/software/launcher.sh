#!/usr/bin/env bash
set -euo pipefail

export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LIBGL_ALWAYS_SOFTWARE=1

binary=/opt/swe-gui/apps/openboardview/runtime/bin/openboardview
if (($# == 0)); then
  board_dir="$HOME/.local/share/openboardview"
  board="$board_dir/ordinary.brd"
  mkdir -p -m 0700 "$board_dir"
  if [[ ! -e "$board" ]]; then
    install -m 0644 /opt/swe-gui/apps/openboardview/ordinary.brd "$board"
  fi
  exec "$binary" -i "$board"
fi
exec "$binary" "$@"
