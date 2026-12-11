#!/usr/bin/env bash
set -Eeuo pipefail

app_root=/opt/swe-gui/apps/fritzing
qt="$app_root/qt/6.8.3/gcc_64"
data="$app_root/share/fritzing"
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LD_LIBRARY_PATH="$app_root/lib:$qt/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export QT_PLUGIN_PATH="$qt/plugins"
export QT_QPA_PLATFORM_PLUGIN_PATH="$qt/plugins/platforms"
export QT_QPA_PLATFORM=xcb
[[ -s $data/parts/parts.db ]] || { printf 'Fritzing parts database missing\n' >&2; exit 1; }
exec "$app_root/bin/Fritzing" -f "$data" -pp "$data/parts" "$@"
