#!/usr/bin/env python3
"""Run a fresh SWESweepGUI campaign without an external coordinating agent."""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import signal
import sys
import threading

sys.dont_write_bytecode = True
os.environ["PYTHONDONTWRITEBYTECODE"] = "1"

from runtime.controller import Controller, load_config, preflight, validate_output


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="action", required=True)
    for action in ("check", "run"):
        command = sub.add_parser(action)
        command.add_argument("--config", type=Path, required=True)
        command.add_argument("--agent", choices=("codex", "claude-code"),
                             help="override agent.backend (default: codex)")
        if action == "run":
            command.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    os.umask(0o077)
    try:
        config = load_config(args.config, backend_override=args.agent)
        if args.action == "check":
            local = preflight(config)
            print(json.dumps({"ok": True, "tasks": config["tasks"],
                              "agent_backend": config["agent"]["backend"],
                              "max_parallel": config["execution"]["max_parallel"],
                              "on_finish": config["execution"]["on_finish"],
                              **local}, indent=2))
            return 0
        output = validate_output(args.output)
        controller = Controller(config, output)
        try:
            preflight(config)
        except Exception as error:
            print(json.dumps(controller.preflight_failed(error), indent=2, sort_keys=True))
            return 1
        cancelled = threading.Event()
        previous = {}
        def interrupt(signum, frame):
            del signum, frame
            cancelled.set()
        for signum in (signal.SIGINT, signal.SIGTERM, signal.SIGHUP):
            previous[signum] = signal.signal(signum, interrupt)
        try:
            controller.cancelled = cancelled
            summary = controller.run()
        finally:
            for signum, handler in previous.items():
                signal.signal(signum, handler)
        print(json.dumps(summary, indent=2, sort_keys=True))
        return 0 if summary["status"] == "completed" else 1
    except (OSError, ValueError, KeyError, TypeError) as error:
        print(f"run.py: {type(error).__name__}: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
