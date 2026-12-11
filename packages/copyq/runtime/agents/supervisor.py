#!/usr/bin/env python3
"""Supervise either CLI through the same fixed task window and submission contract."""

from __future__ import annotations

import argparse
from datetime import datetime, timedelta, timezone
import hashlib
import json
import os
from pathlib import Path
import re
import signal
import subprocess
import time
import uuid

try:
    from .submission import close_submission, read_submission
    from .agent_backends import CodexBackend, ClaudeCodeBackend, codex_events
except ImportError:  # Uploaded guest files live in one flat directory.
    from submission import close_submission, read_submission
    from agent_backends import CodexBackend, ClaudeCodeBackend, codex_events


CODEX = ("/home/qa/.local/share/swe-sweep-gui-codex/node_modules/"
         "@openai/codex-linux-x64/vendor/x86_64-unknown-linux-musl/bin/codex")
CODEX_HOME = "/home/qa/.codex-swe-sweep-gui"
CLAUDE = "/home/qa/.local/share/swe-sweep-gui-claude-code/claude"
CLAUDE_HOME = "/home/qa/.claude-swe-sweep-gui"
WORK = Path("/home/qa/work")
REPORT = Path("/home/qa/output/qa_report.html")
COVERAGE = Path("/home/qa/output/coverage.html")
RUNS = Path("/home/qa/output/agent_runs")
SYSTEM = Path("/opt/swe-gui/task/system.md")
USER = Path("/opt/swe-gui/task/user.txt")

CLI_VERSION = "codex-cli 0.153.2"
CHECKPOINT_SECONDS = 1800
STOP_GRACE_SECONDS = 30
RETRY_INITIAL_SECONDS = 15
RETRY_MAX_SECONDS = 300
MIN_TURN_INTERVAL_SECONDS = 30
IDLE_TIMEOUT_SECONDS = 1800
POLL_SECONDS = 1.0


def _now() -> str:
    return datetime.now(timezone.utc).isoformat()


def _save(path: Path, data: dict) -> None:
    temporary = path.with_suffix(path.suffix + ".tmp")
    temporary.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    temporary.replace(path)


def _sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def _uuid(value: object) -> str | None:
    try:
        return str(uuid.UUID(value)) if isinstance(value, str) else None
    except ValueError:
        return None


def _continuation_prompt(remaining: int) -> bytes:
    return (f"Continue the original task instructions in this same session. "
            f"Approximately {remaining} seconds remain in the original task window. "
            "When you are ready to stop, run swe-sweep-gui-submit with no arguments.\n").encode("utf-8")


def _remaining(window: dict) -> float:
    """Usable wall time; the final grace is reserved for stopping the child."""
    if window["start"] is None:
        return float("inf")
    return max(0.0, window["start"] + window["max"] - window["grace"] - time.monotonic())


def _parent_alive(window: dict, interrupted: list[bool]) -> bool:
    if window.get("parent_pid") is not None and os.getppid() != window["parent_pid"]:
        interrupted[0] = True
    return not interrupted[0]


def _submitted(run_dir: Path, window: dict) -> dict | None:
    deadline = window.get("effective_deadline_monotonic_ns")
    if deadline is None or not (run_dir / "submission").exists():
        return None
    return read_submission(run_dir, deadline)


def _wait(run_dir: Path, receipt: dict, window: dict, interrupted: list[bool],
          seconds: float, kind: str) -> None:
    started = time.monotonic()
    until = started + min(max(0.0, seconds), _remaining(window))
    receipt["waiting"] = {"kind": kind, "started_at": _now(),
                          "planned_seconds": round(until - started, 3)}
    _save(run_dir / "run_receipt.json", receipt)
    while (_parent_alive(window, interrupted) and time.monotonic() < until
           and not _submitted(run_dir, window)):
        time.sleep(min(POLL_SECONDS, max(0.0, until - time.monotonic())))
    receipt[kind + "_seconds"] = round(receipt.get(kind + "_seconds", 0.0)
                                          + time.monotonic() - started, 3)
    receipt["waiting"] = None
    _save(run_dir / "run_receipt.json", receipt)


def _activity(paths: tuple[Path, ...]) -> tuple:
    """Observe log/artifact writes, without mistaking supervisor receipts for work."""
    result = []
    for path in paths:
        try:
            stat = path.stat()
            result.append((stat.st_size, stat.st_mtime_ns))
        except OSError:
            result.append(None)
    return tuple(result)


def _await_gate(run_dir: Path, number: int, interrupted: list[bool], window: dict) -> bool:
    gate_dir = run_dir / "gates"
    gate_dir.mkdir(mode=0o700, exist_ok=True)
    request = gate_dir / f"request-{number:03d}.json"
    if request.exists():
        item = json.loads(request.read_text(encoding="utf-8"))
        if (item.get("attempt") != run_dir.name or item.get("turn") != number
                or not re.fullmatch(r"[0-9a-f]{32}", str(item.get("token", "")))):
            raise ValueError("invalid existing gate request")
        token = item["token"]
    else:
        token = uuid.uuid4().hex
        _save(request, {"attempt": run_dir.name, "turn": number, "token": token})
    approval = Path("/opt/swe-gui/network/gates") / run_dir.name / f"{number:03d}.json"
    until = time.monotonic() + min(180, _remaining(window))
    while time.monotonic() < until and _parent_alive(window, interrupted):
        if _submitted(run_dir, window):
            return False
        if approval.is_file() and not approval.is_symlink():
            try:
                accepted = json.loads(approval.read_text(encoding="utf-8"))
            except (OSError, json.JSONDecodeError):
                accepted = {}
            if accepted == {"attempt": run_dir.name, "turn": number, "token": token}:
                return True
        time.sleep(min(POLL_SECONDS, max(0.0, until - time.monotonic())))
    return False


def _events(path: Path) -> dict:
    """Preserve the original Codex event-reader interface for existing callers."""
    return codex_events(path)


def _error_class(stderr: Path, messages: list[str]) -> str:
    # Codex emits this advisory as an error item even when model requests work.
    # Remove only the known fallback sentence, preserving any other error on the
    # same line; a real model-not-found response must still stop the supervisor.
    fallback = (r"Model metadata for `[^`\r\n]+` not found\. Defaulting to fallback "
                r"metadata; this can degrade performance and cause issues\.")
    diagnostic = re.sub(fallback, "", stderr.read_text(
        encoding="utf-8", errors="replace")[-12000:]).lower()
    detail = diagnostic + "\n" + re.sub(fallback, "", "\n".join(messages)[-12000:]).lower()
    if re.search(r"insufficient[_ -]?quota|quota (?:exceeded|exhausted)|credit balance|insufficient credits|billing|payment required|\b402\b", detail):
        return "quota_or_billing"
    if re.search(r"unauthorized|invalid api key|authentication failed|invalid.*credential|\b401\b", detail):
        return "authentication"
    if re.search(r"model[_ -]not[_ -]found|model.*(?:not found|unsupported|does not exist)|"
                 r"unknown model|model.*not available (?:for|to) (?:your|this)", detail):
        return "model_unavailable"
    if re.search(r"invalid (?:configuration|config)|error (?:loading|parsing) config|"
                 r"unknown (?:argument|option)|unrecognized (?:argument|option)|"
                 r"unexpected argument|unsupported (?:reasoning|parameter)", detail):
        return "configuration"
    # These are input failures. Replaying the same session without changing its
    # payload cannot recover, and must not consume the remaining wall budget.
    # Numeric codes require HTTP/status context: tool diagnostics can mention
    # unrelated line numbers or identifiers such as 413.
    if re.search(r"body_too_large|request_too_large|payload too large|request (?:entity|body) too large|"
                 r"\b(?:api\s+error|http(?:/\d(?:\.\d)?)?(?:\s+(?:error|status))?|status(?:[_ -]code)?)"
                 r"[\"']?\s*[:=]?\s*[\"']?413\b", detail):
        return "request_too_large"
    if re.search(r"context_length_exceeded|maximum context length|prompt (?:is )?too long|"
                 r"(?:exceeds?|exceeded) (?:the |this model.s )?context (?:length|window)|"
                 r"context (?:length|window) (?:limit )?exceeded", detail):
        return "context_length_exceeded"
    # Earlier reconnect warnings must not override a genuine permanent error.
    # Retry only diagnostics that identify a provider or transport failure.
    if re.search(r"\b429\s+too many requests\b|\b(?:http(?:/\d(?:\.\d)?)?(?:\s+(?:error|status))?|"
                 r"status(?:[_ -]code)?|unexpected status)[\"']?\s*[:=]?\s*[\"']?"
                 r"(?:429|5[0-9]{2})\b|\b5[0-9]{2}\s+(?:bad gateway|service unavailable|"
                 r"gateway timeout|internal server error)\b|"
                 r"temporar(?:y|ily) unavailable|service unavailable|"
                 r"connection (?:reset|refused|closed)|(?:connect|read|request) timed? out|"
                 r"network timeout|stream disconnected before completion|"
                 r"error decoding response body|dns (?:lookup|resolution) failed", detail):
        return "transient_or_unknown"
    return "unclassified_error"


def _checkpoint(run_dir: Path, receipt: dict, elapsed: float, reason: str) -> bool:
    index = len(receipt["checkpoints"]) + 1
    folder = run_dir / "checkpoints"
    folder.mkdir(exist_ok=True)
    changed = False
    artifacts = {}
    for name, source in (("report", REPORT), ("coverage", COVERAGE)):
        if source.is_symlink() or not source.is_file():
            artifacts[name] = {"present": False}
            receipt["latest_artifacts"][name] = artifacts[name]
            continue
        data = source.read_bytes()
        previous = receipt["latest_artifacts"].get(name, {})
        item = {"present": bool(data), "bytes": len(data), "sha256": _sha(data),
                "source": str(source)}
        if data and item["sha256"] != previous.get("sha256"):
            relative = f"checkpoints/{index:04d}-{name}.html"
            (run_dir / relative).write_bytes(data)
            item["snapshot"] = relative
            changed = True
        elif data and previous.get("snapshot"):
            item["snapshot"] = previous["snapshot"]
        artifacts[name] = item
        receipt["latest_artifacts"][name] = item
    checkpoint = {"index": index, "at": _now(), "elapsed_seconds": round(elapsed, 3),
                  "reason": reason, "phase": receipt["phase"], "artifacts": artifacts}
    _save(folder / f"{index:04d}.json", checkpoint)
    receipt["checkpoints"].append(checkpoint)
    _save(run_dir / "run_receipt.json", receipt)
    return changed


def _turn(run_dir: Path, receipt: dict, command: list[str], prompt: bytes,
          env: dict[str, str], window: dict, phase: str,
          expected_thread: str | None, interrupted: list[bool], backend=None) -> dict | None:
    number = len(receipt["turns"]) + 1
    folder = run_dir / "turns" / f"turn-{number:03d}"
    folder.mkdir(mode=0o700)
    prompt_path = folder / "prompt.txt"
    prompt_path.write_bytes(prompt)
    backend = backend or CodexBackend(CODEX, CODEX_HOME)
    command = backend.turn_command(command, folder, expected_thread)
    entry = {"number": number, "kind": phase, "started_at": _now(),
             "command": command, "prompt_path": f"turns/turn-{number:03d}/prompt.txt",
             "prompt_sha256": _sha(prompt), "resume_thread_id": expected_thread}
    receipt["current_turn"] = entry
    receipt["phase"] = phase
    _save(run_dir / "run_receipt.json", receipt)
    with prompt_path.open("rb") as stdin, (folder / "events.jsonl").open("wb") as stdout, \
            (folder / "stderr.log").open("wb") as stderr:
        if (not _parent_alive(window, interrupted) or _remaining(window) <= 0
                or _submitted(run_dir, window)):
            receipt["current_turn"] = None
            return None
        if window["start"] is None:
            started_ns = time.monotonic_ns()
            window["started_monotonic_ns"] = started_ns
            window["start"] = started_ns / 1_000_000_000
            window["effective_deadline_monotonic_ns"] = (
                started_ns + int((window["max"] - window["grace"]) * 1_000_000_000))
            _save(run_dir / "submission_context.json", {
                "attempt": run_dir.name,
                "model_started_monotonic_ns": started_ns,
                "effective_deadline_monotonic_ns": window["effective_deadline_monotonic_ns"]})
        try:
            child = subprocess.Popen(command, cwd=WORK, env=env, stdin=stdin,
                                     stdout=stdout, stderr=stderr, start_new_session=True)
        except OSError as exc:
            entry.update(finished_at=_now(), elapsed_seconds=0.0, exit_code=127,
                         timed_out=False, idle_timed_out=False, stop_reason="spawn_failed",
                         interrupted=interrupted[0], thread_id=None, identity_ok=False,
                         observed_thread_ids=[], terminal_events=[], tool_actions=0,
                         output_tokens=0, completed_turn=False, error_class="configuration",
                         spawn_error=f"{type(exc).__name__}: {exc}")
            receipt["turns"].append(entry)
            receipt["current_turn"] = None
            _save(run_dir / "run_receipt.json", receipt)
            return entry
        child_started = time.monotonic()
        if receipt["model_started_at"] is None:
            started_at = datetime.now(timezone.utc)
            receipt["model_started_at"] = started_at.isoformat()
            receipt["deadline_at"] = (started_at + timedelta(seconds=window["max"])).isoformat()
        start = window["start"]
        boundary = start + (window["testing"] if phase == "testing" else window["max"])
        deadline = boundary - window["grace"]
        hard_deadline = start + window["max"]
        entry.update(child_pid=child.pid, deadline_elapsed_seconds=round(deadline - start, 3))
        _save(run_dir / "run_receipt.json", receipt)
        checkpoint_at = start + CHECKPOINT_SECONDS * (
            int((child_started - start) / CHECKPOINT_SECONDS) + 1)
        stop_at = None
        timed_out = False
        idle_timed_out = False
        stop_reason = None
        watched = (folder / "events.jsonl", folder / "stderr.log", REPORT, COVERAGE)
        activity = _activity(watched)
        last_activity = child_started
        while child.poll() is None:
            clock = time.monotonic()
            if clock >= hard_deadline:
                try:
                    os.killpg(child.pid, signal.SIGKILL)
                except ProcessLookupError:
                    pass
            if clock >= checkpoint_at:
                _checkpoint(run_dir, receipt, clock - start, "periodic")
                checkpoint_at += CHECKPOINT_SECONDS
            current_activity = _activity(watched)
            if current_activity != activity:
                last_activity = clock
                activity = current_activity
            if os.getppid() != receipt["parent_pid"]:
                interrupted[0] = True
                stop_reason = "parent_changed"
            submission = None if interrupted[0] else _submitted(run_dir, window)
            clock = time.monotonic()
            if submission and stop_at is None:
                stop_reason = "submitted"
                stop_at = clock
                try:
                    os.killpg(child.pid, signal.SIGTERM)
                except ProcessLookupError:
                    pass
            idle = clock - last_activity >= IDLE_TIMEOUT_SECONDS
            if interrupted[0] or (not submission and clock >= deadline) or (not submission and idle):
                timed_out = timed_out or (not submission and clock >= deadline)
                if stop_at is None:
                    idle_timed_out = idle and not interrupted[0] and clock < deadline
                    stop_reason = stop_reason or ("interrupted" if interrupted[0] else
                        "deadline" if clock >= deadline else "idle_timeout")
                    stop_at = clock
                    try:
                        os.killpg(child.pid, signal.SIGTERM)
                    except ProcessLookupError:
                        pass
            if stop_at is not None and clock >= min(stop_at + window["grace"], hard_deadline):
                try:
                    os.killpg(child.pid, signal.SIGKILL)
                except ProcessLookupError:
                    pass
            next_check = min(hard_deadline, stop_at + window["grace"] if stop_at is not None else deadline)
            time.sleep(min(POLL_SECONDS, max(0.0, next_check - time.monotonic())))
        code = child.wait()
        if stop_at is not None or code != 0:
            # Reap failed-turn tools before recovery; preserve successful GUI background work.
            try:
                os.killpg(child.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
    ended = time.monotonic()
    evidence = (_events(folder / "events.jsonl") if backend.key == "codex"
                else backend.events(folder / "events.jsonl"))
    if "final_message" in evidence:
        (folder / "final_message.md").write_text(evidence["final_message"], encoding="utf-8")
    normalized = {_uuid(value) for value in evidence["thread_ids"]}
    thread_id = next(iter(normalized)) if len(normalized) == 1 else None
    identity_ok = bool(thread_id and (expected_thread is None or thread_id == expected_thread))
    completed = bool(code == 0 and identity_ok and evidence["terminal_events"]
                     and evidence["terminal_events"][-1] == "turn.completed")
    if not completed and code == 0 and stop_at is None:
        # exit(0) without a valid completed turn is still a failed attempt.
        try:
            os.killpg(child.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
    entry.update(finished_at=_now(), elapsed_seconds=round(ended - child_started, 3),
                 exit_code=code, timed_out=timed_out, interrupted=interrupted[0],
                 idle_timed_out=idle_timed_out, stop_reason=stop_reason,
                 last_activity_elapsed_seconds=round(last_activity - start, 3),
                 observed_thread_ids=evidence["thread_ids"],
                 thread_id=thread_id, identity_ok=identity_ok,
                 terminal_events=evidence["terminal_events"],
                 tool_actions=evidence["tool_actions"],
                 output_tokens=evidence["output_tokens"], completed_turn=completed,
                 error_class=None if completed else _error_class(
                     folder / "stderr.log", evidence["error_messages"]))
    receipt["active_model_seconds"] = round(receipt["active_model_seconds"] +
                                             ended - child_started, 3)
    receipt["output_tokens"] += entry["output_tokens"]
    receipt["turns"].append(entry)
    receipt["current_turn"] = None
    entry["artifact_changed"] = _checkpoint(run_dir, receipt, ended - start,
                                             f"turn_{number}_ended")
    _save(run_dir / "run_receipt.json", receipt)
    return entry


def _restore_submission(run_dir: Path) -> None:
    """Keep the canonical guest outputs usable by the existing artifact test."""
    for source, target in ((run_dir / "submission/qa_report.html", REPORT),
                           (run_dir / "submission/coverage.html", COVERAGE)):
        temporary = target.with_name(target.name + ".submit-" + uuid.uuid4().hex)
        try:
            temporary.write_bytes(source.read_bytes())
            temporary.replace(target)
        finally:
            temporary.unlink(missing_ok=True)


def main(default_backend: str = "codex") -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--attempt", required=True)
    parser.add_argument("--max-seconds", type=int, default=21600)
    parser.add_argument("--model", required=True)
    parser.add_argument("--reasoning-effort", default="")
    parser.add_argument("--agent", choices=("codex", "claude-code"), default=default_backend)
    args = parser.parse_args()
    if not re.fullmatch(r"attempt-[0-9a-f]{32}", args.attempt):
        raise ValueError("invalid attempt ID")
    if not 2 <= args.max_seconds <= 21600:
        raise ValueError("invalid wall budget")
    backend = (CodexBackend(CODEX, CODEX_HOME) if args.agent == "codex"
               else ClaudeCodeBackend(CLAUDE, CLAUDE_HOME))
    backend.validate_effort(args.reasoning_effort)
    if not all(path.is_file() for path in (SYSTEM, USER, *backend.config_files())):
        raise RuntimeError(f"task instructions or private {backend.key} home are incomplete")
    if not WORK.is_dir() or not RUNS.is_dir():
        raise RuntimeError("guest work/output directories are unavailable")
    if any(path.exists() or path.is_symlink() for path in (REPORT, COVERAGE)):
        raise RuntimeError("report or coverage artifact from an earlier trial is still present")
    run_dir = RUNS / args.attempt
    run_dir.mkdir(mode=0o700, exist_ok=False)
    (run_dir / "turns").mkdir(mode=0o700)
    env = backend.environment(os.environ)
    cli_version = subprocess.check_output(
        [backend.binary, "--version"], text=True, env=env, timeout=30).strip()
    expected_version = CLI_VERSION if backend.key == "codex" else backend.version
    if cli_version != expected_version:
        raise RuntimeError(f"unexpected {backend.key} CLI version: {cli_version}")
    asset_tag = Path("/sys/devices/virtual/dmi/id/board_asset_tag")
    receipt = {"phase": "starting", "started_at": _now(),
               "model_started_at": None, "deadline_at": None,
               "model": args.model, "reasoning_effort": args.reasoning_effort, "cli_version": cli_version,
               "cwd": str(WORK), "backend": backend.key, "agent_home": backend.home,
               "system_path": str(SYSTEM), "system_sha256": _sha(SYSTEM.read_bytes()),
               "user_path": str(USER), "user_sha256": _sha(USER.read_bytes()),
               "max_seconds": args.max_seconds,
               "supervisor_pid": os.getpid(), "parent_pid": os.getppid(),
               "instance_id": asset_tag.read_text().strip() if asset_tag.exists() else None,
               "thread_id": None, "turns": [], "current_turn": None,
               "checkpoints": [], "latest_artifacts": {},
               "active_model_seconds": 0.0, "output_tokens": 0,
               "transient_retries": 0, "consecutive_transient_failures": 0,
               "recovery_attempts": 0, "successful_recoveries": 0,
               "watchdog_recoveries": 0, "network_gate_failures": 0,
               "retry_wait_seconds": 0.0, "early_finish_wait_seconds": 0.0,
               "network_gate_wait_seconds": 0.0, "waiting": None,
               "timing_semantics": "fixed wall clock from first child spawn; child lifetime includes stalls",
               "outcome": None, "report_present": False, "coverage_present": False,
               "completed_turn": False}
    if backend.key == "codex":
        receipt["codex_home"] = backend.home
    record_path = run_dir / "run_receipt.json"
    _save(record_path, receipt)
    interrupted = [False]

    def stop_child(_signum, _frame):
        interrupted[0] = True

    for sig in (signal.SIGTERM, signal.SIGHUP, signal.SIGINT):
        signal.signal(sig, stop_child)

    base = backend.command(args.model, args.reasoning_effort, SYSTEM)
    grace = min(STOP_GRACE_SECONDS, args.max_seconds / 2)
    window = {"start": None, "max": args.max_seconds,
              "testing": args.max_seconds,
              "grace": grace, "parent_pid": receipt["parent_pid"],
              "started_monotonic_ns": None,
              "effective_deadline_monotonic_ns": None}
    env["SWE_SWEEP_GUI_RUN_DIR"] = str(run_dir)
    prompt = USER.read_bytes()
    thread_id = None
    outcome = "incomplete"
    completion_reason = None
    submission = None
    pending_recovery = False
    while not interrupted[0]:
        phase = "testing"
        submission = _submitted(run_dir, window)
        if submission:
            outcome = "completed" if thread_id else "thread_identity_failed"
            completion_reason = "submitted" if thread_id else None
            break
        if _remaining(window) <= 0:
            outcome = "budget_exhausted"
            break
        command = base.copy()
        gate_started = time.monotonic()
        gate_ok = _await_gate(run_dir, len(receipt["turns"]) + 1, interrupted, window)
        receipt["network_gate_wait_seconds"] = round(
            receipt["network_gate_wait_seconds"] + time.monotonic() - gate_started, 3)
        if interrupted[0]:
            outcome = "interrupted"
            break
        submission = _submitted(run_dir, window)
        if submission:
            outcome = "completed" if thread_id else "thread_identity_failed"
            completion_reason = "submitted" if thread_id else None
            break
        if not gate_ok:
            receipt["network_gate_failures"] += 1
            pending_recovery = pending_recovery or window["start"] is not None
        # Never spawn another model process after a gate consumed the remaining time.
        if _remaining(window) <= 0:
            outcome = "budget_exhausted"
            break
        if not gate_ok:
            # Initial isolation is a prerequisite. Once running, permit the same gate
            # to be approved later, but never bypass approval or extend the deadline.
            if window["start"] is None:
                outcome = "network_gate_failed"
                break
            pending_recovery = True
            _wait(run_dir, receipt, window, interrupted, RETRY_INITIAL_SECONDS, "retry_wait")
            continue
        if pending_recovery:
            receipt["recovery_attempts"] += 1
        turn = _turn(run_dir, receipt, command, prompt, env, window, phase,
                     thread_id, interrupted, backend)
        if turn is None:
            submission = None if interrupted[0] else _submitted(run_dir, window)
            if submission:
                outcome = "completed" if thread_id else "thread_identity_failed"
                completion_reason = "submitted" if thread_id else None
            else:
                outcome = "interrupted" if interrupted[0] else "budget_exhausted"
            break
        observed = turn["observed_thread_ids"]
        # Absent identity is retryable only when no tools ran and no successful turn
        # was claimed. Any malformed, multiple, or different identity is fatal.
        missing_identity = (not observed and turn["tool_actions"] == 0
                            and not turn["completed_turn"]
                            and "turn.completed" not in turn["terminal_events"]
                            and turn["exit_code"] != 0)
        if not turn["identity_ok"] and not missing_identity:
            outcome = "thread_identity_failed"
            break
        if thread_id is None and turn["identity_ok"]:
            thread_id = turn["thread_id"]
            receipt["thread_id"] = thread_id
        if interrupted[0]:
            outcome = "interrupted"
            break
        submission = _submitted(run_dir, window)
        if submission:
            outcome = "completed" if thread_id else "thread_identity_failed"
            completion_reason = "submitted" if thread_id else None
            break
        if turn["idle_timed_out"]:
            receipt["watchdog_recoveries"] += 1
            if not turn["completed_turn"]:
                pending_recovery = True
        if turn["timed_out"]:
            # Preserve recovery observations even when stopping grace crosses the
            # boundary, or a resumed turn completes while handling final TERM.
            if turn["completed_turn"]:
                if pending_recovery:
                    receipt["successful_recoveries"] += 1
                pending_recovery = False
                receipt["consecutive_transient_failures"] = 0
            outcome = "budget_exhausted"
            break
        if not turn["completed_turn"]:
            if turn["error_class"] != "transient_or_unknown":
                outcome = ("unclassified_error" if turn["error_class"] == "unclassified_error"
                           else "permanent_error")
                break
            receipt["transient_retries"] += 1
            receipt["consecutive_transient_failures"] += 1
            pending_recovery = True
            # Bound the exponent as well as the delay for very fast recurring errors.
            delay = min(RETRY_MAX_SECONDS, RETRY_INITIAL_SECONDS *
                        2 ** min(receipt["consecutive_transient_failures"] - 1, 10))
            _wait(run_dir, receipt, window, interrupted, delay, "retry_wait")
        else:
            if pending_recovery:
                receipt["successful_recoveries"] += 1
            pending_recovery = False
            receipt["consecutive_transient_failures"] = 0
            _wait(run_dir, receipt, window, interrupted,
                  max(0, MIN_TURN_INTERVAL_SECONDS - turn["elapsed_seconds"]),
                  "early_finish_wait")
        # Until a thread identity exists, retries must receive the original task.
        prompt = (_continuation_prompt(max(0, int(window["start"] + window["max"]
                                                  - time.monotonic())))
                  if thread_id else USER.read_bytes())
        _save(record_path, receipt)
    if interrupted[0]:
        outcome = "interrupted"
        completion_reason = None

    closed_submission = close_submission(run_dir)
    if outcome == "budget_exhausted" and not interrupted[0]:
        submission = closed_submission
        if submission and thread_id:
            outcome = "completed"
            completion_reason = "submitted"

    if completion_reason == "submitted":
        submission = _submitted(run_dir, window)
        if submission is None:
            outcome = "submission_invalid"
            completion_reason = None
        else:
            try:
                _restore_submission(run_dir)
            except OSError:
                outcome = "submission_invalid"
                completion_reason = None

    elapsed = time.monotonic() - window["start"] if window["start"] is not None else 0.0
    _checkpoint(run_dir, receipt, elapsed, "terminal")
    report = receipt["latest_artifacts"].get("report", {})
    coverage = receipt["latest_artifacts"].get("coverage", {})
    if outcome == "budget_exhausted":
        completion_reason = "deadline"
        if report.get("present") and coverage.get("present"):
            outcome = "completed"
    if completion_reason == "submitted":
        report = {"present": True, "sha256": submission["report_sha256"]}
        coverage = {"present": True, "sha256": submission["coverage_sha256"]}
    if completion_reason is None:
        completion_reason = outcome
    receipt["unrecovered_at_deadline"] = bool(
        (outcome == "budget_exhausted" or completion_reason == "deadline")
        and pending_recovery)
    receipt["last_turn_completed"] = bool(receipt["turns"] and receipt["turns"][-1]["completed_turn"])
    receipt["successful_turn_count"] = sum(bool(turn["completed_turn"]) for turn in receipt["turns"])
    receipt["health_status"] = (
        "submitted" if completion_reason == "submitted" else
        "unrecovered" if receipt["unrecovered_at_deadline"] else
        "failed" if outcome not in ("budget_exhausted", "completed") else
        "unconfirmed_at_deadline" if not receipt["successful_turn_count"] else
        "deadline_interrupted" if not receipt["last_turn_completed"] else
        "recovered" if receipt["successful_recoveries"] else "no_recovery_needed")
    receipt.update(phase="exited", finished_at=_now(), elapsed_seconds=round(elapsed, 3),
                   outcome=outcome, completion_reason=completion_reason,
                   submission=submission if completion_reason == "submitted" else None,
                   submitted_elapsed_seconds=(round((submission["submitted_monotonic_ns"] -
                       window["started_monotonic_ns"]) / 1_000_000_000, 3)
                       if completion_reason == "submitted" else None),
                   report_present=report.get("present") is True,
                   coverage_present=coverage.get("present") is True,
                   report_sha256=report.get("sha256") if report.get("present") else None,
                   coverage_sha256=coverage.get("sha256") if coverage.get("present") else None,
                   completed_turn=bool(outcome == "completed" and report.get("present")
                                       and coverage.get("present")))
    code = (0 if receipt["completed_turn"] else 78 if outcome == "permanent_error"
            else 124 if outcome == "budget_exhausted" else 70)
    receipt["exit_code"] = code
    _save(record_path, receipt)
    print(json.dumps({"receipt": str(record_path), "exit_code": code,
                      "completed_turn": receipt["completed_turn"],
                      "outcome": outcome, "thread_id": thread_id}), flush=True)
    return code


if __name__ == "__main__":
    raise SystemExit(main())
