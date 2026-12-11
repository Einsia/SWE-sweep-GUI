#!/usr/bin/env bash
set -euo pipefail

app_root=/opt/swe-gui/apps/luminancehdr
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LANG="${LANG:-en_US.UTF-8}"
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
settings_dir="$XDG_CONFIG_HOME/Luminance HDR Development Team"
settings_file="$settings_dir/Luminance HDR.conf"
mkdir -p "$settings_dir"
if [[ ! -e "$settings_file" ]]; then
  printf '[Raw_Conversion_Options]\nwarn_new_demosicing_algos=false\n' > "$settings_file"
fi
exec "$app_root/bin/luminance-hdr" "$@"
