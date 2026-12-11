#!/usr/bin/env bash
set -Eeuo pipefail
app_root=/opt/swe-gui/apps/featherpad
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export QT_IM_MODULE=fcitx
export XMODIFIERS=@im=fcitx
fcitx_config="${XDG_CONFIG_HOME:-$HOME/.config}/fcitx5"
mkdir -p "$fcitx_config"
if [[ ! -e "$fcitx_config/profile" ]]; then
  cp "$app_root/share/fcitx-profile" "$fcitx_config/profile"
fi
if ! pgrep -u "$(id -u)" -x fcitx5 >/dev/null; then
  fcitx5 -d >/dev/null 2>&1
fi
if (($# == 0)); then
  mkdir -p /home/qa/work
  if [[ ! -e /home/qa/work/office-note.txt ]]; then
    cp "$app_root/share/office-note.txt" /home/qa/work/office-note.txt
  fi
  exec "$app_root/bin/featherpad" --standalone /home/qa/work/office-note.txt
fi
exec "$app_root/bin/featherpad" --standalone "$@"
