#!/usr/bin/env bash
set -euo pipefail

export DISPLAY="${DISPLAY:-:0}" LANG="${LANG:-en_US.UTF-8}" TZ="${TZ:-UTC}"
install -d /home/qa/work
cd /home/qa/work
template=/opt/swe-gui/apps/muse/share/muse-4.3/templates/midiGM.med
case "${MUSE_COMPONENT_MODE:-base}" in
  base) muse_binary=/opt/swe-gui/apps/muse/bin/muse4 ;;
  fluid)
    muse_binary=/opt/swe-gui/apps/muse/bin/muse4
    export MESS_PATH=/opt/swe-gui/optional/fluid-build/synti/fluidsynth
    test -s "$MESS_PATH/fluid_synth.so"
    ;;
  lv2)
    lv2_host=/opt/swe-gui/optional/lv2-host
    export APPDIR=/opt/swe-gui/optional/lv2-root
    export LV2_PATH=/opt/swe-gui/optional/vitalium/lib/lv2${LV2_PATH:+:$LV2_PATH}
    export LD_LIBRARY_PATH="$lv2_host/lib/muse-4.3/modules${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    muse_binary="$lv2_host/bin/muse4"
    test -x "$muse_binary"
    test -s /opt/swe-gui/optional/vitalium/lib/lv2/vitalium.lv2/vitalium-lv2.so
    ;;
  *) printf 'MUSE_COMPONENT_MODE must be base, fluid, or lv2\n' >&2; exit 2 ;;
esac
test -s "$template"
if [[ ! -e working.med ]]; then
  cp "$template" working.med
fi
(
  for _ in $(seq 1 30); do
    notice=$(xdotool search --onlyvisible --name '^Did you know[?]' 2>/dev/null | head -1 || :)
    if [[ -n "$notice" ]]; then
      xdotool windowactivate --sync "$notice" || :
      xdotool key --window "$notice" Return || :
      break
    fi
    sleep 1
  done
) &
case "${MUSE_AUDIO_MODE:-dummy}" in
  dummy) exec "$muse_binary" -a -F /home/qa/work/working.med "$@" ;;
  jack) exec "$muse_binary" -F /home/qa/work/working.med "$@" ;;
  *) printf 'MUSE_AUDIO_MODE must be dummy or jack\n' >&2; exit 2 ;;
esac
