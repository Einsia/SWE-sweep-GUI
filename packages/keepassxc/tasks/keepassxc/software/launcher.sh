#!/usr/bin/env bash
set -euo pipefail
app_root=/opt/swe-gui/apps/keepassxc
export XDG_DATA_DIRS="$app_root/share:/usr/local/share:/usr/share"
export QT_QPA_PLATFORM=xcb

if (( $# > 0 )); then
  exec "$app_root/bin/keepassxc" --allow-screencapture "$@"
fi

demo=/opt/swe-gui/materials/keepassxc-demo.kdbx
work="${HOME}/work"
mkdir -p "$work"
copy="$work/keepassxc-demo.kdbx"
if [[ ! -e "$copy" ]]; then
  install -m 0600 "$demo" "$copy"
fi
exec "$app_root/bin/keepassxc" --allow-screencapture --pw-stdin "$copy" <<<'secret'
