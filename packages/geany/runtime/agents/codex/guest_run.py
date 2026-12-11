#!/usr/bin/env python3
"""Compatibility entry point for the shared guest supervisor."""
import sys
from pathlib import Path

if __package__:
    from .. import supervisor as _shared
else:
    # Source checkout uses a parent directory; deployment uploads flat files.
    shared_dir = Path(__file__).resolve().parent
    if not (shared_dir / "supervisor.py").is_file():
        shared_dir = shared_dir.parent
    sys.path.insert(0, str(shared_dir))
    import supervisor as _shared

if __name__ == "__main__":
    raise SystemExit(_shared.main())
sys.modules[__name__] = _shared
