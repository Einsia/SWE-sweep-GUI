#!/usr/bin/env bash
set -Eeuo pipefail

app_root=/opt/swe-gui/apps/vcvrack
user_root="$HOME/.local/share/swe-sweep-gui-rack"
plugin_root="$user_root/plugins-lin-x64/Fundamental"
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"

mkdir -p "$plugin_root" /home/qa/work
if [[ ! -f "$user_root/settings.json" ]]; then
  printf '%s\n' '{"showTipsOnLaunch":false,"language":"en"}' > "$user_root/settings.json"
fi
if [[ ! -f "$plugin_root/plugin.so" ]] || ! printf '%s  %s\n' e1e970fd10c4f217293553daa1177616348d5af25ce27f313de9ce4d79dcd9d5 "$plugin_root/plugin.so" | sha256sum --status --check -; then
  tar -xzf "$app_root/fundamental-runtime.tar.gz" -C "$plugin_root" --no-same-owner
fi
if [[ "$#" == 0 ]]; then
  if [[ ! -f /home/qa/work/garden.vcv ]]; then
    cp "$app_root/garden.vcv" /home/qa/work/garden.vcv
  fi
  set -- /home/qa/work/garden.vcv
fi
cd "$app_root"
exec ./Rack --system "$app_root" --user "$user_root" "$@"
