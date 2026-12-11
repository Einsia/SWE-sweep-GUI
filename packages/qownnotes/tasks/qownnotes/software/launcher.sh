#!/usr/bin/env bash
set -Eeuo pipefail

export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
work=/home/qa/work
notes="$work/notes"
config="$HOME/.config/PBE/QOwnNotes.conf"
mkdir -p "$notes" "$(dirname "$config")"
if [[ ! -e "$notes/Meeting.md" ]] &&
   ! find "$notes" -maxdepth 1 -type f -name '*.md' -print -quit | grep -q .; then
  cp /opt/swe-gui/apps/qownnotes/materials/notes.md "$notes/Meeting.md"
fi
if [[ ! -e "$config" ]]; then
  printf '[General]\nnotesPath=%s\nguiFirstRunInit=true\nallowOnlyOneAppInstance=false\nshowSystemTray=false\ncheckForUpdates=false\n[appMetrics]\nnotificationShown=true\nenabled=false\n' "$notes" > "$config"
fi
exec /opt/swe-gui/apps/qownnotes/bin/QOwnNotes "$@"
