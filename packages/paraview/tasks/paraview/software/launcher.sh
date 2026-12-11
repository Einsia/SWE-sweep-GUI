#!/usr/bin/env bash
set -euo pipefail

export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export TZ=UTC

exec /opt/swe-gui/app/bin/paraview --no-mpi "$@"
