#!/usr/bin/env bash
set -Eeuo pipefail

fixed_root=/opt/swe-gui/app
qt_root="$fixed_root/qt/6.7.2/gcc_64"
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LD_LIBRARY_PATH="$qt_root/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export QT_PLUGIN_PATH="$qt_root/plugins"
export QT_QPA_PLATFORM_PLUGIN_PATH="$qt_root/plugins/platforms"

if ! pgrep -u "$(id -u)" -x jackd >/dev/null; then
  jackd --no-realtime -d dummy -r 48000 -p 1024 > "$HOME/qtractor-jack.log" 2>&1 &
  sleep 3
fi
exec "$fixed_root/bin/qtractor" "$@"
