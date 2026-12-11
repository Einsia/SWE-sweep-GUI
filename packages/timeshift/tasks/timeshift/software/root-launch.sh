#!/usr/bin/env bash
set -Eeuo pipefail
[[ "$(id -u)" -eq 0 && "$#" -eq 0 && "${DISPLAY:-}" == :0 ]]
[[ "${XAUTHORITY:-}" == /* && -r "$XAUTHORITY" ]]
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
export XDG_DATA_DIRS=/opt/swe-gui/apps/timeshift/share:/usr/local/share:/usr/share
exec /usr/bin/unshare --net -- /opt/swe-gui/apps/timeshift/bin/timeshift-gtk
