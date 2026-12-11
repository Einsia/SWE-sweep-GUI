#!/usr/bin/env bash
set -euo pipefail

export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-/home/qa/.Xauthority}"
export QT_API=pyqt5
export TZ=UTC
export LANG=en_US.UTF-8
export OMP_NUM_THREADS="${OMP_NUM_THREADS:-2}"
export OPENBLAS_NUM_THREADS="${OPENBLAS_NUM_THREADS:-2}"
export MKL_NUM_THREADS="${MKL_NUM_THREADS:-2}"

if [[ -d /home/qa/work ]]; then
    cd /home/qa/work
fi

exec /opt/swe-gui/apps/orange/venv/bin/python -m Orange.canvas --no-splash --no-welcome "$@"
