#!/usr/bin/env bash
set -Eeuo pipefail

image=/var/lib/swe-gui/timeshift/snapshots.img
expected_uuid_file=/var/lib/swe-gui/timeshift/snapshot-uuid
[[ "$(id -u)" -eq 0 && -f "$image" && -r "$expected_uuid_file" ]] || exit 1

existing="$(losetup --associated "$image" --noheadings --output NAME)" || exit 1
if [[ -z "$existing" ]]; then
  device="$(losetup --find --show "$image")"
else
  mapfile -t attached <<< "$existing"
  (( ${#attached[@]} == 1 )) || { printf 'Timeshift snapshot image has multiple loop devices\n' >&2; exit 1; }
  device="${attached[0]//[[:space:]]/}"
fi
[[ "$device" =~ ^/dev/loop[0-9]+$ ]] || exit 1
[[ "$(blkid -s UUID -o value "$device")" == "$(<"$expected_uuid_file")" ]] || exit 1
printf '%s\n' "$device" > /var/lib/swe-gui/timeshift/loop-device
