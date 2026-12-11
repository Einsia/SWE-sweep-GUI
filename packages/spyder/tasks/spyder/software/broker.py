#!/usr/bin/env python3
"""Launch Spyder children inside the systemd service network namespace."""

import json
import os
import socket
import subprocess


if os.environ.get("LISTEN_FDS") != "1" or os.environ.get("LISTEN_PID") != str(os.getpid()):
    raise SystemExit("Expected one systemd activation socket")

listener = socket.socket(fileno=3)
listener.settimeout(1)
children = []
while True:
    children = [child for child in children if child.poll() is None]
    try:
        connection, _ = listener.accept()
    except socket.timeout:
        continue
    with connection:
        connection.settimeout(3)
        try:
            request = connection.recv(16384)
            args = json.loads(request)
            if not isinstance(args, list) or len(args) > 32 or any(
                not isinstance(arg, str) or "\x00" in arg or len(arg) > 4096 for arg in args
            ):
                raise ValueError("Invalid Spyder arguments")
            child = subprocess.Popen(["/opt/swe-gui/app/bin/spyder", *args], cwd="/home/qa",
                                     start_new_session=True)
            children.append(child)
            connection.sendall(f"ok {child.pid}\n".encode())
        except (OSError, ValueError, json.JSONDecodeError) as exc:
            connection.sendall(("error: " + str(exc) + "\n").encode())
