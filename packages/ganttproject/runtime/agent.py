"""Harbor adapter for a preinstalled Codex CLI in a sealed desktop guest."""

from __future__ import annotations

import asyncio
import hashlib
import json
from pathlib import Path
import shlex
import shutil
import uuid

from harbor.agents.base import BaseAgent

from .timing import GUEST_EXEC_TIMEOUT_SECONDS, MODEL_BUDGET_SECONDS
from .backends import backend_spec, normalize_backend, validate_effort


GUEST_AGENT_DIR = "/home/qa/.local/share/swe-sweep-gui-agent"
GUEST_CODEX_HOME = "/home/qa/.codex-swe-sweep-gui"
GUEST_CODEX = ("/home/qa/.local/share/swe-sweep-gui-codex/node_modules/"
               "@openai/codex-linux-x64/vendor/x86_64-unknown-linux-musl/bin/codex")
GUEST_RUNS = "/home/qa/output/agent_runs"
CLI_VERSION = "codex-cli 0.153.2"


def guest_run_command(attempt: str, model: str, effort: str, budget_seconds: int = MODEL_BUDGET_SECONDS) -> str:
    return shlex.join([
        "/usr/bin/gnome-session-inhibit", "--inhibit", "idle",
        "--app-id", "swe-sweep-gui",
        "--reason", "Bounded GUI QA trial",
        "/usr/bin/python3", f"{GUEST_AGENT_DIR}/guest_run.py",
        "--attempt", attempt, "--max-seconds", str(budget_seconds),
        "--model", model, "--reasoning-effort", effort,
    ])


class SWESweepGUICodexAgent(BaseAgent):
    """Run one task through an already installed, relay configured Codex CLI."""

    def __init__(self, *args, reasoning_effort: str = "", backend: str = "codex", integration_seconds: int | None = None, **kwargs):
        model = kwargs.pop("model_name", None)
        self.backend = normalize_backend(backend)
        self.spec = backend_spec(self.backend)
        reasoning_effort = validate_effort(self.backend, reasoning_effort)
        if not model:
            raise ValueError("explicit model is required")
        if integration_seconds is not None and (type(integration_seconds) is not int or
                                                not 120 <= integration_seconds <= 3600):
            raise ValueError("integration_seconds must be 120-3600")
        super().__init__(*args, model_name=model, **kwargs)
        self.selected_model = model
        self.reasoning_effort = reasoning_effort
        self.budget_seconds = integration_seconds or MODEL_BUDGET_SECONDS

    @staticmethod
    def name() -> str:
        return "swe-sweep-gui-cli"

    def version(self) -> str:
        return self.spec["version"] + "-sealed"

    async def setup(self, environment) -> None:
        if not environment.instance_id or not environment.session.is_dir():
            raise ValueError("a staged SWESweepGUIEnvironment session is required")
        home = self.spec["home"]
        checks = [
            "test -r /opt/swe-gui/task/system.md",
            "test -r /opt/swe-gui/task/user.txt",
            "test -r /opt/swe-gui/task/report_template.html",
            f"test -r {home}/{self.spec['config_name']}",
            f"test -r {home}/{self.spec['auth_name']}",
            "test -r /opt/swe-gui/network/relay-ca.pem",
            f"test -r {GUEST_AGENT_DIR}/guest_run.py",
            f"test -x {GUEST_AGENT_DIR}/submission.py",
            "test -x /usr/local/bin/swe-sweep-gui-submit",
            f"test \"$({self.spec['cli_path']} --version)\" = {shlex.quote(self.spec['cli_version'])}",
        ]
        if self.backend == "codex":
            checks.append(f"grep -Fx 'model_instructions_file = \"/opt/swe-gui/task/system.md\"' {home}/config.toml")
        command = " && ".join(checks)
        result = await environment.exec(command, user="qa", timeout_sec=30)
        if result.return_code:
            raise RuntimeError("task, relay configuration, or preinstalled CLI check failed")

    async def _collect(self, environment, attempt: str, destination: Path) -> None:
        destination.mkdir(parents=True, exist_ok=True)
        remote = f"{GUEST_RUNS}/{attempt}"
        errors = []
        try:
            await environment.download_dir(remote, destination / "agent_run")
        except Exception as exc:
            errors.append(f"agent run collection: {type(exc).__name__}: {exc}")
        try:
            receipt = destination / "agent_run/run_receipt.json"
            summary = json.loads(receipt.read_text(encoding="utf-8")) if receipt.is_file() else {}
            has_report = summary.get("report_present") is True
            if summary.get("completion_reason") == "submitted":
                submission = summary.get("submission")
                if not isinstance(submission, dict) or submission.get("attempt") != attempt:
                    raise ValueError("submitted receipt lacks matching attempt")
                snapshot_dir = destination / "agent_run" / "submission"
                if snapshot_dir.is_symlink() or not snapshot_dir.is_dir():
                    raise FileNotFoundError("submitted snapshot directory is missing")
                for name, filename in (("report", "qa_report.html"), ("coverage", "coverage.html")):
                    source = snapshot_dir / filename
                    if source.is_symlink() or not source.is_file():
                        raise FileNotFoundError(f"submitted {name} snapshot is missing")
                    digest = hashlib.sha256(source.read_bytes()).hexdigest()
                    if digest != summary.get(f"{name}_sha256") or digest != submission.get(f"{name}_sha256"):
                        raise ValueError(f"submitted {name} snapshot hash differs")
                    shutil.copyfile(source, destination / filename)
            else:
                probe = await environment.exec(
                    "test -f /home/qa/output/qa_report.html && test ! -L /home/qa/output/qa_report.html",
                    user="qa", timeout_sec=30)
                if probe.return_code == 0:
                    target = destination / ("qa_report.html" if has_report else "qa_report_unverified.html")
                    await environment.download_file("/home/qa/output/qa_report.html", target)
                    if has_report and hashlib.sha256(target.read_bytes()).hexdigest() != summary.get("report_sha256"):
                        raise ValueError("final report changed after guest receipt")
                elif has_report:
                    raise FileNotFoundError("final report declared in guest receipt is missing")
                if summary.get("coverage_present") is True:
                    target = destination / "coverage.html"
                    await environment.download_file("/home/qa/output/coverage.html", target)
                    if hashlib.sha256(target.read_bytes()).hexdigest() != summary.get("coverage_sha256"):
                        raise ValueError("final coverage changed after guest receipt")
        except Exception as exc:
            errors.append(f"report collection: {type(exc).__name__}: {exc}")
        if errors:
            diagnostic = destination / "collection_error.txt"
            diagnostic.write_text("\n".join(errors) + "\n", encoding="utf-8")
            raise RuntimeError(f"guest artifact collection failed; see {diagnostic}")

    async def run(self, instruction, environment, context) -> None:
        del instruction  # The staged user.txt is the sole initial CLI input.
        attempt = f"attempt-{uuid.uuid4().hex}"
        output = self.logs_dir / attempt
        command = guest_run_command(attempt, self.selected_model, self.reasoning_effort,
                                    self.budget_seconds)
        result = None
        try:
            result = await environment.exec(command, cwd="/home/qa/work", user="qa",
                                            timeout_sec=GUEST_EXEC_TIMEOUT_SECONDS)
        except asyncio.CancelledError:
            # The controller owns final collection after confirming guest exit.
            # Do not start fresh SSH children while the runner is being cancelled.
            raise
        except Exception:
            await self._collect(environment, attempt, output)
            raise
        else:
            await self._collect(environment, attempt, output)
        receipt_path = output / "agent_run/run_receipt.json"
        if not receipt_path.is_file():
            code = result.return_code if result is not None else "no remote result"
            raise RuntimeError(f"agent run returned {code} without a run receipt")
        receipt = json.loads(receipt_path.read_text(encoding="utf-8"))
        if receipt.get("completed_turn"):
            for name, filename in (("report", "qa_report.html"), ("coverage", "coverage.html")):
                artifact = output / filename
                if (receipt.get(f"{name}_present") is not True or not artifact.is_file()
                        or hashlib.sha256(artifact.read_bytes()).hexdigest()
                        != receipt.get(f"{name}_sha256")):
                    raise RuntimeError(f"completed agent run lacks matching {name} artifact")
        context.n_output_tokens = receipt.get("output_tokens")
        context.metadata = {
            "model_transport": self.backend.replace("-", "_") + "_cli_relay",
            "backend": self.backend, "cli_version": receipt.get("cli_version"),
            "instance_id": environment.instance_id,
            "cli_exit_code": receipt.get("exit_code"), "remote_exec_code": result.return_code,
            "completed_turn": receipt.get("completed_turn", False),
            "thread_id": receipt.get("thread_id"), "outcome": receipt.get("outcome"),
            "completion_reason": receipt.get("completion_reason"),
            "submission": receipt.get("submission"),
            "submitted_elapsed_seconds": receipt.get("submitted_elapsed_seconds"),
            "model_started_at": receipt.get("model_started_at"),
            "deadline_at": receipt.get("deadline_at"),
            "elapsed_seconds": receipt.get("elapsed_seconds"),
            "active_model_seconds": receipt.get("active_model_seconds"),
            "turn_count": len(receipt.get("turns", [])),
            "report_present": receipt.get("report_present") is True and
                              (output / "qa_report.html").is_file(),
            "coverage_present": receipt.get("coverage_present") is True and
                                (output / "coverage.html").is_file(),
            "agent_run": str(output),
        }
        code = receipt.get("exit_code")
        expected_exit = code if code is None or code >= 0 else 128 + abs(code)
        if result.return_code != expected_exit:
            raise RuntimeError("remote exec and agent receipt exit codes disagree")
        if result.return_code != 0 or not receipt.get("completed_turn"):
            raise RuntimeError(f"agent trial did not complete: {receipt.get('outcome')}; see {output}")


# Preserve the original import path for existing Harbor configurations.
SWESweepGUIAgent = SWESweepGUICodexAgent
