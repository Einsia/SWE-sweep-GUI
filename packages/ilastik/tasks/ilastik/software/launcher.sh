#!/usr/bin/env bash
set -Eeuo pipefail
export DISPLAY="${DISPLAY:-:0}"
export XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export QT_QPA_PLATFORM=xcb
export PYTHONNOUSERSITE=1
export PYTHONPATH=/opt/swe-gui/apps/ilastik/compat
export OMP_NUM_THREADS=4 OPENBLAS_NUM_THREADS=4 MKL_NUM_THREADS=4
export VOLUMINA_SHOW_3D_WIDGET=0
exec /opt/swe-gui/apps/ilastik/env/bin/python -m ilastik "$@"
