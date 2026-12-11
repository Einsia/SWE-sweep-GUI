"""Fail-closed rollback for the Logseq-only guest egress table."""

from __future__ import annotations

import os
from pathlib import Path
import subprocess

from logseq_ipc import live_fixed_processes


TABLE = "swe_sweep_gui_guest_egress"
SLICE_CGROUP = "/system.slice/system-sweguilogseq.slice"
FIXED_EXE = Path("/opt/swe-gui/apps/logseq/runtime/logseq")
UNITS = (
    "swe-sweep-gui-logseq-cli.service",
    "swe-sweep-gui-logseq-gui.service",
    "swe-sweep-gui-logseq-monitor.service",
)


def run(argv: list[str], *, check: bool = True) -> subprocess.CompletedProcess:
    return subprocess.run(argv, check=check, capture_output=True, text=True, timeout=10)


def unit_state(unit: str) -> dict[str, str]:
    done = run(["/bin/systemctl", "show", "--no-pager", unit,
                "-p", "ActiveState", "-p", "MainPID", "-p", "ControlGroup"])
    return dict(line.split("=", 1) for line in done.stdout.splitlines() if "=" in line)


def inactive(state: dict[str, str]) -> bool:
    try:
        return state.get("ActiveState") in ("inactive", "failed", "") and int(state["MainPID"]) == 0
    except (KeyError, TypeError, ValueError):
        return False


def rollback() -> None:
    if os.geteuid() != 0:
        raise PermissionError("Logseq rollback requires root")
    errors = []
    for unit in UNITS:
        try:
            state = unit_state(unit)
            if inactive(state):
                continue
            group = state.get("ControlGroup", "")
            if not group.startswith(SLICE_CGROUP + "/"):
                raise ValueError(f"{unit}: live unit is outside the declared slice")
            run(["/bin/systemctl", "stop", unit])
        except (OSError, ValueError, subprocess.CalledProcessError,
                subprocess.TimeoutExpired) as exc:
            errors.append(f"{unit}: {type(exc).__name__}: {exc}")
    for unit in UNITS:
        try:
            if not inactive(unit_state(unit)):
                errors.append(f"{unit}: stopped state is unconfirmed")
        except (OSError, ValueError, subprocess.CalledProcessError,
                subprocess.TimeoutExpired) as exc:
            errors.append(f"{unit}: final state unknown: {type(exc).__name__}: {exc}")
    try:
        workers = live_fixed_processes(FIXED_EXE, 1001, SLICE_CGROUP)
        if workers:
            errors.append(f"Fixed Logseq processes remain: {workers}")
    except (OSError, ValueError, RuntimeError) as exc:
        errors.append(f"Fixed Logseq stop status unknown: {type(exc).__name__}: {exc}")
    if errors:
        raise RuntimeError("Egress table retained: " + "; ".join(errors))
    present = run(["/usr/sbin/nft", "list", "table", "inet", TABLE], check=False)
    if present.returncode == 0:
        run(["/usr/sbin/nft", "delete", "table", "inet", TABLE])


if __name__ == "__main__":
    rollback()
