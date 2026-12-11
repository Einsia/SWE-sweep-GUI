#!/usr/bin/env bash
set -euo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export LIBGL_ALWAYS_SOFTWARE=1
export BESPOKE_DATA_DIR="${BESPOKE_DATA_DIR:-/home/qa/.bespoke-qa}"
mkdir -p "$BESPOKE_DATA_DIR"
if [[ ! -e "$BESPOKE_DATA_DIR/userprefs.json" ]]; then
  printf '{"show_welcome_screen": false}\n' > "$BESPOKE_DATA_DIR/userprefs.json"
fi
pulseaudio --start --exit-idle-time=-1 >/dev/null 2>&1 || :
if (( $# > 0 )); then
  exec /opt/swe-gui/apps/bespokesynth/bin/BespokeSynth "$@"
fi
work_dir="${HOME}/work"
install -d "$work_dir"
example=/opt/swe-gui/apps/bespokesynth/share/BespokeSynth/resource/userdata_original/savestate/example__sequencing_sequencers.bsk
working="$work_dir/working.bsk"
if [[ ! -e "$working" ]]; then
  cp -- "$example" "$working"
fi
exec /opt/swe-gui/apps/bespokesynth/bin/BespokeSynth "$working"
