#!/usr/bin/env bash
set -euo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"

marker=/run/swe-sweep-gui-logseq/active
if [[ -e $marker ]]; then
  [[ ! -L $marker ]] || { echo 'Logseq IPC marker is linked' >&2; exit 1; }
  [[ -f $marker ]] || { echo 'Logseq IPC marker is not regular' >&2; exit 1; }
  [[ $(stat -c '%u:%a' -- "$marker") == 0:644 ]] || {
    echo 'Logseq IPC marker owner or mode changed' >&2; exit 1;
  }
  systemctl is-active --quiet swe-sweep-gui-logseq-monitor.service
  systemctl is-active --quiet swe-sweep-gui-logseq-gui.service
  exit 0
fi

exec /opt/swe-gui/apps/logseq/runtime/logseq --no-sandbox --password-store=basic --disable-gpu "$@"
