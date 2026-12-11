#!/usr/bin/env python3
"""Validate the installed immutable application before writing its install receipt."""
import hashlib
import importlib.metadata as metadata
import json
from pathlib import Path
import sys

root = Path(sys.argv[1])
provenance = json.loads(Path(sys.argv[2]).read_text())
expected_python = provenance["python_major_minor"]
actual_python = f"{sys.version_info.major}.{sys.version_info.minor}"
if actual_python != expected_python:
    raise SystemExit(f"Python ABI mismatch: {actual_python} != {expected_python}")
for relative, expected in provenance["runtime_identity_files"].items():
    actual = hashlib.sha256((root / relative).read_bytes()).hexdigest()
    if actual != expected:
        raise SystemExit(f"Runtime identity mismatch: {relative}")
observed = {}
for name, expected in provenance["bundled_python_dependencies"].items():
    actual = metadata.version(name)
    if actual != expected:
        raise SystemExit(f"Dependency mismatch: {name} {actual} != {expected}")
    observed[name] = actual
print(json.dumps({"identity": "verified", "python": sys.version.split()[0], "dependencies": observed}, sort_keys=True))
