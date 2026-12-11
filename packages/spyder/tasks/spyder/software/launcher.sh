#!/usr/bin/env bash
set -euo pipefail
exec /usr/bin/python3 - "$@" <<'PY'
import json
import os
from pathlib import Path
import signal
import socket
import sys

with socket.socket(socket.AF_UNIX) as connection:
    connection.settimeout(10)
    connection.connect("/run/swe-sweep-gui/spyder-netns-launch.sock")
    connection.sendall(json.dumps(sys.argv[1:]).encode())
    response = connection.recv(4096).decode().strip()
if not response.startswith("ok ") or not response[3:].isdigit():
    raise SystemExit(response or "Spyder launcher received no response")
pid = int(response[3:])
if os.environ.get("SWE_SWEEP_GUI_LAUNCH_PID_FILE"):
    try:
        Path(os.environ["SWE_SWEEP_GUI_LAUNCH_PID_FILE"]).write_text(f"{pid}\n")
    except OSError:
        os.killpg(pid, signal.SIGTERM)
        raise
PY
