#!/usr/bin/env bash
set -euo pipefail
app_root=/opt/swe-gui/apps/bleachbit
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export PYTHONPATH="$app_root/local/lib/python3.10/dist-packages${PYTHONPATH:+:$PYTHONPATH}"
export XDG_DATA_DIRS="$app_root/share:/usr/local/share:/usr/share"
export BLEACHBIT_TEST_OPTIONS_DIR="$HOME/.config/swe-sweep-gui-bleachbit"
export SUDO_UID="$(id -u)" SUDO_GID="$(id -g)" SUDO_USER="$(id -un)"
umask 077
mkdir -p -- "$BLEACHBIT_TEST_OPTIONS_DIR"
if [[ ! -e "$BLEACHBIT_TEST_OPTIONS_DIR/bleachbit.ini" ]]; then
  printf '[bleachbit]\nversion = 6.0.2\nfirst_start = False\ncheck_online_updates = False\n' > "$BLEACHBIT_TEST_OPTIONS_DIR/bleachbit.ini"
fi
python_flags=()
if [[ "${0##*/}" == bleachbit-no-psutil ]]; then
  # -S excludes system site-packages while PYTHONPATH retains the fixed application.
  python_flags=(-S)
fi
if (( $# == 0 )); then
  exec python3 "${python_flags[@]}" "$app_root/bin/bleachbit" --gui --no-first-start --no-check-online-updates
fi
exec python3 "${python_flags[@]}" "$app_root/bin/bleachbit" "$@"
