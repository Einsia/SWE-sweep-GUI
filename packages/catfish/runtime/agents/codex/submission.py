#!/usr/bin/env python3
"""Compatibility entry point for the backend-independent submission helper."""
import importlib.util
from pathlib import Path
import sys

if __package__:
    from .. import submission as _shared
else:
    source = Path(__file__).resolve().parents[1] / "submission.py"
    spec = importlib.util.spec_from_file_location("swe_sweep_gui_submission", source)
    _shared = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(_shared)

if __name__ == "__main__":
    raise SystemExit(_shared.main())
sys.modules[__name__] = _shared
