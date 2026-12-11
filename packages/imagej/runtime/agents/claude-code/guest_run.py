#!/usr/bin/env python3
"""Run Claude Code through the shared guest supervisor."""
from pathlib import Path
import sys

shared_dir = Path(__file__).resolve().parent
if not (shared_dir / "supervisor.py").is_file():
    shared_dir = shared_dir.parent
sys.path.insert(0, str(shared_dir))
import supervisor

if __name__ == "__main__":
    raise SystemExit(supervisor.main(default_backend="claude-code"))
