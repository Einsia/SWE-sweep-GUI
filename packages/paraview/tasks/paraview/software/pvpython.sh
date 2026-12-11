#!/usr/bin/env bash
set -euo pipefail
exec /opt/swe-gui/app/bin/pvpython --no-mpi "$@"
