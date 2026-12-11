#!/usr/bin/env bash
set -Eeuo pipefail
export MOZ_ENABLE_WAYLAND=0
exec /opt/swe-gui/apps/zotero/zotero "$@"
