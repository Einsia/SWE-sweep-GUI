#!/usr/bin/env bash
set -Eeuo pipefail
runtime=/opt/swe-gui/apps/authpass/runtime
[[ -x "$runtime/authpass" && -d "$runtime/data/flutter_assets" ]] || {
  echo 'AuthPass fixed runtime is not installed' >&2
  exit 1
}
[[ -f "$runtime/lib/libargon2_ffi_plugin.so" ]] || {
  echo 'AuthPass Argon2 plugin is not installed' >&2
  exit 1
}
export LD_LIBRARY_PATH="$runtime/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
cd "$runtime/lib"
exec "$runtime/authpass" "$@"
