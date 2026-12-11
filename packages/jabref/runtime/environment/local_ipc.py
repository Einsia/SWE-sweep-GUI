"""Validate an exact localhost TCP exception declared by this task."""

from __future__ import annotations

import json
from pathlib import Path
import re


RESERVED_PORTS = {5000, 18443}


def ports_from_app_config(data: object, app: str) -> tuple[int, ...]:
    if not isinstance(data, dict) or data.get("app") != app:
        raise ValueError("loopback IPC declaration belongs to a different app")
    if "loopback_ipc" not in data:
        return ()
    ipc = data["loopback_ipc"]
    if not isinstance(ipc, dict) or set(ipc) != {"tcp_ports", "purpose"}:
        raise ValueError("loopback_ipc needs only tcp_ports and purpose")
    ports = ipc["tcp_ports"]
    purpose = ipc["purpose"]
    if not isinstance(purpose, str) or not purpose.strip() or len(purpose) > 300:
        raise ValueError("loopback_ipc purpose must be a short nonempty string")
    if not isinstance(ports, list) or not 1 <= len(ports) <= 16:
        raise ValueError("loopback_ipc needs 1..16 exact TCP ports")
    if any(type(port) is not int or not 1024 <= port <= 65535 or port in RESERVED_PORTS
           for port in ports) or len(set(ports)) != len(ports):
        raise ValueError("loopback_ipc ports must be distinct, non-reserved integers in 1024..65535")
    return tuple(sorted(ports))


def declared_ports(root: Path, app: str) -> tuple[int, ...]:
    if not re.fullmatch(r"[a-z][a-z0-9]*", app):
        raise ValueError("invalid app slug for loopback IPC")
    path = root / "tasks" / app / "software" / "app.json"
    if path.is_symlink() or not path.is_file():
        raise ValueError(f"missing software declaration: {path}")
    return ports_from_app_config(json.loads(path.read_text(encoding="utf-8")), app)
