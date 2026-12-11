#!/usr/bin/env bash
set -Eeuo pipefail
app_root=/opt/swe-gui/apps/handbrake
example=/home/qa/work/handbrake-example.mp4
export XDG_DATA_DIRS="$app_root/share:/usr/local/share:/usr/share"
if [[ ! -s "$example" ]]; then
  ffmpeg -hide_banner -loglevel error -loop 1 \
    -i "$app_root/assets/colors.png" -t 5 -r 25 \
    -vf scale=640:360 -c:v libx264 -pix_fmt yuv420p -an -y "$example"
fi
exec "$app_root/bin/ghb" --device "$example" --preset 'Fast 1080p30'
