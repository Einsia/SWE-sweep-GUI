"""Validate the exact localhost ports needed by the GanttProject task."""

from __future__ import annotations

import json
from pathlib import Path


TASK_PORTS = {"ganttproject": (8899,)}
RESERVED_PORTS = {5000, 18443}


def ports_from_app_config(data: object, app: str) -> tuple[int, ...]:
    if app not in TASK_PORTS or not isinstance(data, dict) or data.get("app") != app:
        raise ValueError("loopback IPC declaration belongs to a different app")
    ipc = data.get("loopback_ipc")
    if not isinstance(ipc, dict) or set(ipc) != {"tcp_ports", "purpose"}:
        raise ValueError("loopback_ipc needs only tcp_ports and purpose")
    purpose = ipc["purpose"]
    ports = ipc["tcp_ports"]
    if not isinstance(purpose, str) or not purpose.strip() or len(purpose) > 300:
        raise ValueError("loopback_ipc purpose must be short and nonempty")
    if not isinstance(ports, list) or any(type(port) is not int or port < 1024 or port > 65535
                                          or port in RESERVED_PORTS for port in ports):
        raise ValueError("loopback_ipc needs valid, non-reserved TCP ports")
    if len(ports) != len(set(ports)) or tuple(sorted(ports)) != TASK_PORTS[app]:
        raise ValueError("loopback_ipc ports differ from the reviewed task ports")
    return TASK_PORTS[app]


def declared_ports(root: Path, app: str) -> tuple[int, ...]:
    if app not in TASK_PORTS:
        raise ValueError("no loopback IPC declaration for this task")
    path = root / "tasks" / app / "software" / "app.json"
    if path.is_symlink() or not path.is_file():
        raise ValueError(f"missing software declaration: {path}")
    return ports_from_app_config(json.loads(path.read_text(encoding="utf-8")), app)
