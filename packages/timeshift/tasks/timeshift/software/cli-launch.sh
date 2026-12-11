#!/usr/bin/env bash
set -Eeuo pipefail

[[ "$(id -u)" -eq 0 && "$#" -gt 0 ]] || exit 2
case "$1" in
  --check|--create|--restore|--delete|--delete-all|--list|--list-snapshots|--list-devices|--version|--help) ;;
  *) printf 'Unsupported Timeshift CLI action: %s\n' "$1" >&2; exit 2 ;;
esac
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
exec /usr/bin/unshare --net -- /opt/swe-gui/apps/timeshift/bin/timeshift "$@"
