#!/usr/bin/env python3
"""Publish one explicit, validated submission for the active guest attempt."""

from __future__ import annotations

import argparse
from contextlib import contextmanager
from datetime import datetime, timezone
import fcntl
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import re
import shutil
import sys
import time
import uuid


REPORT = Path("/home/qa/output/qa_report.html")
COVERAGE = Path("/home/qa/output/coverage.html")
TEMPLATE = Path("/opt/swe-gui/task/report_template.html")
VALIDATOR = Path("/opt/swe-gui/task/validate_report.py")
ATTEMPT = re.compile(r"attempt-[0-9a-f]{32}\Z")


def _sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


@contextmanager
def _lock(run_dir: Path):
    with (run_dir / "submission.lock").open("a+b") as stream:
        fcntl.flock(stream, fcntl.LOCK_EX)
        try:
            yield
        finally:
            fcntl.flock(stream, fcntl.LOCK_UN)


def _context(run_dir: Path) -> dict:
    path = run_dir / "submission_context.json"
    if not ATTEMPT.fullmatch(run_dir.name) or path.is_symlink() or not path.is_file():
        raise ValueError("active attempt context is missing")
    context = json.loads(path.read_text(encoding="utf-8"))
    start = context.get("model_started_monotonic_ns")
    deadline = context.get("effective_deadline_monotonic_ns")
    if (context.get("attempt") != run_dir.name or type(start) is not int
            or type(deadline) is not int or start <= 0 or deadline <= start):
        raise ValueError("active attempt context is invalid")
    return context


def read_submission(run_dir: Path, effective_deadline_monotonic_ns: int | None = None) -> dict | None:
    """Return a complete attempt-bound submission, or None if absent/invalid."""
    try:
        context = _context(run_dir)
        if (effective_deadline_monotonic_ns is not None and
                context["effective_deadline_monotonic_ns"] != effective_deadline_monotonic_ns):
            return None
        directory = run_dir / "submission"
        metadata = directory / "submission.json"
        if directory.is_symlink() or not directory.is_dir() or metadata.is_symlink():
            return None
        item = json.loads(metadata.read_text(encoding="utf-8"))
        stamp = item.get("submitted_monotonic_ns")
        if (item.get("attempt") != run_dir.name or "reason" in item or "summary" in item
                or type(stamp) is not int
                or not context["model_started_monotonic_ns"] <= stamp <= context["effective_deadline_monotonic_ns"]):
            return None
        for name, field in (("qa_report.html", "report_sha256"),
                            ("coverage.html", "coverage_sha256")):
            path = directory / name
            if path.is_symlink() or not path.is_file() or not path.stat().st_size:
                return None
            if _sha(path) != item.get(field):
                return None
        return item
    except (OSError, ValueError, KeyError, TypeError, UnicodeError, json.JSONDecodeError):
        return None


def _validate(report: Path, coverage: Path, template: Path, validator: Path) -> None:
    if validator.is_symlink() or not validator.is_file():
        raise ValueError("report validator is unavailable")
    spec = importlib.util.spec_from_file_location("swe_sweep_gui_report_validator", validator)
    if spec is None or spec.loader is None:
        raise ValueError("report validator cannot be loaded")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    reasons = module.validate_artifacts(report, coverage, template)
    if reasons:
        raise ValueError("submission artifacts invalid: " + "; ".join(reasons))


def _submit_locked(run_dir: Path, *, report: Path,
                   coverage: Path, template: Path, validator: Path) -> dict:
    context = _context(run_dir)
    existing = read_submission(run_dir, context["effective_deadline_monotonic_ns"])
    if existing is not None:
        return existing
    if context.get("closed_at") is not None:
        raise ValueError("active attempt has already ended")
    if (run_dir / "submission").exists():
        raise ValueError("an invalid submission already exists for this attempt")
    if time.monotonic_ns() > context["effective_deadline_monotonic_ns"]:
        raise ValueError("submission deadline has passed")
    temporary = run_dir / (".submission-" + uuid.uuid4().hex)
    temporary.mkdir(mode=0o700)
    try:
        for source, name in ((report, "qa_report.html"), (coverage, "coverage.html")):
            if source.is_symlink() or not source.is_file():
                raise ValueError(f"{name} is missing or linked")
            (temporary / name).write_bytes(source.read_bytes())
        _validate(temporary / "qa_report.html", temporary / "coverage.html", template, validator)
        report_sha256 = _sha(temporary / "qa_report.html")
        coverage_sha256 = _sha(temporary / "coverage.html")
        stamp = time.monotonic_ns()
        if stamp > context["effective_deadline_monotonic_ns"]:
            raise ValueError("submission deadline has passed")
        item = {"attempt": run_dir.name,
                "submitted_at": datetime.now(timezone.utc).isoformat(),
                "submitted_monotonic_ns": stamp,
                "report_sha256": report_sha256,
                "coverage_sha256": coverage_sha256}
        (temporary / "submission.json").write_text(
            json.dumps(item, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        try:
            temporary.rename(run_dir / "submission")
        except FileExistsError:
            winner = read_submission(run_dir, context["effective_deadline_monotonic_ns"])
            if winner is None:
                raise ValueError("concurrent submission is invalid") from None
            return winner
        return item
    finally:
        if temporary.exists():
            shutil.rmtree(temporary)


def submit(run_dir: Path, *, report: Path = REPORT,
           coverage: Path = COVERAGE, template: Path = TEMPLATE,
           validator: Path = VALIDATOR) -> dict:
    with _lock(run_dir):
        return _submit_locked(run_dir, report=report,
                              coverage=coverage, template=template, validator=validator)


def close_submission(run_dir: Path) -> dict | None:
    """Seal the request window and return any submission published before closure."""
    path = run_dir / "submission_context.json"
    if not path.is_file():
        return None
    with _lock(run_dir):
        context = _context(run_dir)
        item = read_submission(run_dir, context["effective_deadline_monotonic_ns"])
        context["closed_at"] = datetime.now(timezone.utc).isoformat()
        temporary = path.with_suffix(".json.tmp")
        temporary.write_text(json.dumps(context, indent=2) + "\n", encoding="utf-8")
        temporary.replace(path)
        return item


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Submit the current SWESweepGUI report and stop testing")
    parser.parse_args(argv)
    value = os.environ.get("SWE_SWEEP_GUI_RUN_DIR")
    if not value:
        print("swe-sweep-gui-submit: active attempt is unavailable", file=sys.stderr)
        return 1
    try:
        item = submit(Path(value))
    except (OSError, ValueError, UnicodeError, json.JSONDecodeError) as error:
        print(f"swe-sweep-gui-submit: {error}", file=sys.stderr)
        return 1
    print(f"Submission accepted for {item['attempt']}. End this turn; no further actions are needed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
