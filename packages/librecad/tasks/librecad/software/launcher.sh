#!/usr/bin/env bash
set -Eeuo pipefail
app_root=/opt/swe-gui/apps/librecad
qt="$app_root/qt/6.7.2/gcc_64"
export LD_LIBRARY_PATH="$qt/lib:$app_root/lib:${LD_LIBRARY_PATH:-}"
export QT_PLUGIN_PATH="$qt/plugins"
export QT_QPA_PLATFORM_PLUGIN_PATH="$qt/plugins/platforms"
export QT_QPA_PLATFORM=xcb
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/LibreCAD"
install -d "$config_dir"
if [[ ! -f "$config_dir/LibreCAD-2.conf" ]]; then
  printf '[Startup]\nFirstLoad=false\n[Defaults]\nUnit=Millimeter\nLanguage=en\nLanguageCmd=en\n' > "$config_dir/LibreCAD-2.conf"
fi
cd /home/qa/work
exec "$app_root/bin/librecad" "$@"
