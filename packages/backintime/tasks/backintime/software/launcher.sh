#!/usr/bin/env bash
set -Eeuo pipefail
runtime_root=/opt/swe-gui/app
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export QT_QPA_PLATFORM=xcb
export PYTHONPATH="$runtime_root/runtime/common"
export PATH="$runtime_root/private-bin:$runtime_root/runtime/common:$PATH"

config_dir="$HOME/.config/backintime"
work_dir="$HOME/work/backintime"
mkdir -p "$config_dir" "$work_dir/input" "$work_dir/backups" "$HOME/.local/share/backintime/mnt"
if [[ ! -e "$config_dir/config" ]]; then
  printf 'Back In Time sample input\n' > "$work_dir/input/notes.txt"
  cat > "$config_dir/config" <<CONFIG
profile1.name=Local backup
profile1.snapshots.mode=local
profile1.snapshots.path=$work_dir/backups
profile1.snapshots.include.1.value=$work_dir/input
profile1.snapshots.include.1.type=0
profile1.snapshots.notify.enabled=false
global.systray=false
CONFIG
fi
exec "$runtime_root/venv/bin/python" "$runtime_root/runtime/qt/app.py" \
  --config "$config_dir/config" "$@"
