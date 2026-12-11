"""Harbor adapters for an already staged, owned native EC2 desktop."""

from __future__ import annotations

import asyncio
import hashlib
import json
import math
import os
from pathlib import Path
import shutil
import shlex
import signal
import sys
from typing import Any

from harbor.agents.base import BaseAgent
from harbor.environments.base import BaseEnvironment, ExecResult
from harbor.environments.capabilities import EnvironmentCapabilities
from harbor.models.task.config import NetworkMode, TaskOS
from harbor.models.verifier.result import VerifierResult
from harbor.verifier.base import BaseVerifier


BUNDLE = Path(__file__).resolve().parents[1]
FLEET = BUNDLE / "runtime" / "fleet.py"
APPS = frozenset(('pixelorama',))
DEFAULT_PROVIDER_PYTHON = sys.executable


async def terminate_process_group(process: asyncio.subprocess.Process, grace: float = 3) -> None:
    """Reap this owned subprocess and kill any children left in its session."""
    try:
        os.killpg(process.pid, signal.SIGTERM)
    except ProcessLookupError:
        pass
    try:
        await asyncio.wait_for(process.wait(), timeout=grace)
    except TimeoutError:
        pass
    finally:
        # A parent can exit before its pipe-holding children; always close the group.
        try:
            os.killpg(process.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
    await process.communicate()


def read_staged_session(session: Path | str, *, app: str | None = None,
                        owner: str | None = None,
                        allow_cleaned: bool = False) -> tuple[Path, dict[str, Any]]:
    """Check local stage identity without contacting EC2 or starting a guest."""
    path = Path(session).expanduser().absolute()
    if path.is_symlink() or not path.is_dir():
        raise ValueError(f"staged session directory is missing or linked: {path}")
    readiness = json.loads((path / "readiness.json").read_text(encoding="utf-8"))
    binding = json.loads((path / "fleet.json").read_text(encoding="utf-8"))
    identity = json.loads((path / "identity.json").read_text(encoding="utf-8"))
    if readiness.get("status") != "ready":
        raise ValueError("session has no completed readiness receipt")
    for key in ("app", "owner", "instance_id", "image_id", "region"):
        if readiness.get(key) != binding.get(key):
            raise ValueError(f"stage receipt and fleet binding disagree on {key}")
    for key in ("app", "owner", "image_id", "region"):
        if readiness.get(key) != identity.get(key):
            raise ValueError(f"stage receipt and session identity disagree on {key}")
    if identity.get("session_id") != binding.get("session_id"):
        raise ValueError("fleet binding and session identity disagree")
    if readiness.get("app") not in APPS or not readiness.get("instance_id"):
        raise ValueError("stage receipt has no supported app or instance")
    if app is not None and readiness["app"] != app:
        raise ValueError("staged app does not match requested task")
    if owner is not None and readiness["owner"] != owner:
        raise ValueError("staged owner does not match requested owner")
    if not allow_cleaned and (path / "cleanup.json").exists():
        raise ValueError("session has already been cleaned up")
    return path, readiness


async def provider_call(action: str, *, session: Path | str,
                        provider_python: str = DEFAULT_PROVIDER_PYTHON,
                        provider_env_file: Path | str | None = None,
                        app: str | None = None, owner: str | None = None,
                        source: Path | str | None = None,
                        target: Path | str | None = None,
                        command: str | None = None, user: str | None = None,
                        cwd: str | None = None,
                        env: dict[str, str] | None = None,
                        timeout_sec: int | float | None = None,
                        allow_missing_report: bool = False, agent: str | None = None) -> dict[str, Any]:
    """Call the system-Python provider and parse its single JSON response."""
    argv = [str(provider_python), str(FLEET), action, "--session", str(session)]
    if agent is not None:
        from runtime.backends import normalize_backend
        argv += ["--agent", normalize_backend(agent)]
    if provider_env_file is not None:
        argv += ["--env-file", str(provider_env_file)]
    if app is not None:
        argv += ["--app", app]
    if owner is not None:
        argv += ["--owner", owner]
    if source is not None:
        argv += ["--source", str(source)]
    if target is not None:
        argv += ["--target", str(target)]
    if command is not None:
        argv += ["--command", command]
    if user is not None:
        argv += ["--user", user]
    if cwd is not None:
        argv += ["--cwd", cwd]
    if timeout_sec is not None:
        argv += ["--timeout", str(math.ceil(timeout_sec))]
    if allow_missing_report:
        argv.append("--allow-missing-report")
    for key, value in (env or {}).items():
        argv += ["--env", f"{key}={value}"]
    process = await asyncio.create_subprocess_exec(
        *argv, stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.PIPE,
        start_new_session=True)
    try:
        stdout, stderr = await process.communicate()
    except asyncio.CancelledError:
        await terminate_process_group(process)
        raise
    if process.returncode != 0:
        detail = stderr.decode("utf-8", errors="replace").strip()[-1600:]
        raise RuntimeError(f"provider {action} failed ({process.returncode}): {detail}")
    try:
        result = json.loads(stdout.decode("utf-8"))
    except (UnicodeDecodeError, json.JSONDecodeError) as exc:
        raise RuntimeError(f"provider {action} returned invalid JSON") from exc
    if not isinstance(result, dict):
        raise RuntimeError(f"provider {action} returned a non-object result")
    return result


class SWESweepGUIEnvironment(BaseEnvironment):
    """Attach Harbor to one explicit SWESweepGUI stage session."""

    def __init__(self, *args, app: str, owner: str, stage_session: str,
                 provider_python: str = DEFAULT_PROVIDER_PYTHON,
                 provider_env_file: str | None = None, **kwargs):
        if app not in APPS or not owner or not stage_session:
            raise ValueError("app, owner and stage_session are required")
        self.app = app
        self.owner = owner
        self.session = Path(stage_session).expanduser().absolute()
        self.provider_python = provider_python
        self.provider_env_file = provider_env_file
        self.instance_id: str | None = None
        self.stage_record: dict[str, Any] = {}
        super().__init__(*args, **kwargs)
        self.default_user = "qa"

    @staticmethod
    def type() -> str:
        return "swe-sweep-gui-native-ec2"

    @property
    def capabilities(self) -> EnvironmentCapabilities:
        # The adapter's agent and verifier write their Harbor logs directly to
        # trial_paths on the host; no guest /logs namespace is provisioned.
        return EnvironmentCapabilities(mounted=True)

    def _validate_definition(self) -> None:
        if not self.environment_dir.is_dir():
            raise FileNotFoundError(self.environment_dir)
        if self.task_env_config.os != TaskOS.LINUX:
            raise ValueError("SWESweepGUI native EC2 tasks require Linux")
        if self._network_policy.network_mode != NetworkMode.PUBLIC:
            raise ValueError("task transport must match the native EC2 provider")

    async def _call(self, action: str, **kwargs) -> dict[str, Any]:
        return await provider_call(
            action, session=self.session,
            provider_python=self.provider_python,
            provider_env_file=self.provider_env_file, **kwargs)

    async def start(self, force_build: bool) -> None:
        if force_build:
            raise ValueError("a staged native EC2 session cannot be rebuilt by Harbor")
        _, readiness = read_staged_session(self.session, app=self.app, owner=self.owner)
        status = await self._call("status")
        for key in ("app", "owner", "instance_id"):
            if status.get(key) != readiness[key]:
                raise ValueError(f"live provider status disagrees on {key}")
        if status.get("instance_state") != "running":
            raise RuntimeError("staged instance is not running; use explicit resume")
        self.stage_record = readiness
        self.instance_id = readiness["instance_id"]

    async def stop(self, delete: bool) -> None:
        # The controller confirms guest exit, collects artifacts, and stops EC2.
        del delete

    async def collect(self) -> dict[str, Any]:
        if self.instance_id is None:
            raise RuntimeError("environment has not attached to a staged instance")
        return await self._call("collect")

    async def smoke(self) -> dict[str, Any]:
        if self.instance_id is None:
            raise RuntimeError("environment has not attached to a staged instance")
        return await self._call("smoke")

    async def exec(self, command: str, cwd: str | None = None,
                   env: dict[str, str] | None = None,
                   timeout_sec: int | None = None,
                   user: str | int | None = None) -> ExecResult:
        if self.instance_id is None:
            raise RuntimeError("environment has not attached to a staged instance")
        if user is not None and user not in ("qa", "root", "user"):
            raise ValueError("guest user must be qa, root or user")
        result = await self._call("exec", command=command, cwd=cwd,
                                  env=env, timeout_sec=timeout_sec,
                                  user=user or "qa")
        return ExecResult.model_validate(result)

    async def upload_file(self, source_path: Path | str, target_path: str) -> None:
        await self._call("upload-file", source=source_path, target=target_path)

    async def upload_dir(self, source_dir: Path | str, target_dir: str) -> None:
        await self._call("upload-dir", source=source_dir, target=target_dir)

    async def download_file(self, source_path: str, target_path: Path | str) -> None:
        await self._call("download-file", source=source_path, target=target_path)

    async def download_dir(self, source_dir: str, target_dir: Path | str) -> None:
        await self._call("download-dir", source=source_dir, target=target_dir)

    async def upload_secret(self, local_path: Path | str,
                            remote_path: str = "/home/qa/.codex-swe-sweep-gui/auth.json") -> None:
        await self._call("upload-secret", source=local_path, target=remote_path)


class SWESweepGUISmokeAgent(BaseAgent):
    """Run the provider's GUI smoke only; no model is installed or invoked."""

    @staticmethod
    def name() -> str:
        return "swe-sweep-gui-gui-smoke"

    def version(self) -> str:
        return "1"

    async def setup(self, environment: BaseEnvironment) -> None:
        if not isinstance(environment, SWESweepGUIEnvironment):
            raise TypeError("SWESweepGUISmokeAgent requires SWESweepGUIEnvironment")

    async def run(self, instruction, environment: BaseEnvironment, context) -> None:
        del instruction
        if not isinstance(environment, SWESweepGUIEnvironment):
            raise TypeError("SWESweepGUISmokeAgent requires SWESweepGUIEnvironment")
        receipt = await environment.smoke()
        report = ("<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\">"
                  "<title>Pixelorama integration smoke</title></head><body>"
                  "<h1>Bug QA Report</h1><h2>Basic Information</h2>"
                  "<p>Software Under Test: Pixelorama</p>"
                  "<p>Software Version: v1.2.5-dev</p>"
                  "<p>Shared Test Environment: Ubuntu 22.04, native EC2 desktop.</p>"
                  "<h2>Bug List</h2><p>No confirmed bugs were found. "
                  "This engineering smoke did not attempt bug discovery.</p></body></html>\n")
        coverage = ("<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\">"
                    "<title>Integration smoke coverage</title></head><body>"
                    "<h1>Integration smoke coverage</h1><p>Only application launch, "
                    "observation, report collection, and Judge transport were checked. "
                    "This is not the 6-hour benchmark run.</p></body></html>\n")
        script = ("from pathlib import Path; p=Path('/home/qa/output'); "
                  "p.mkdir(parents=True, exist_ok=True); "
                  f"(p/'qa_report.html').write_text({report!r}, encoding='utf-8'); "
                  f"(p/'coverage.html').write_text({coverage!r}, encoding='utf-8')")
        write_result = await environment._call(
            "exec", user="qa", command=shlex.join(["python3", "-c", script]))
        if write_result.get("return_code") != 0:
            raise RuntimeError("integration smoke could not write its empty report and coverage")
        self.logs_dir.mkdir(parents=True, exist_ok=True)
        (self.logs_dir / "smoke_receipt.json").write_text(
            json.dumps(receipt, indent=2, sort_keys=True) + "\n", encoding="utf-8")
        context.metadata = {
            "instance_id": environment.instance_id,
            "smoke_receipt": receipt.get("smoke_receipt"),
            "model_attempt": False,
        }


class CollectionVerifier(BaseVerifier):
    """Collect the report; control-side LLM judging is a separate action."""

    async def verify(self) -> VerifierResult:
        if not isinstance(self.environment, SWESweepGUIEnvironment):
            raise TypeError("CollectionVerifier requires SWESweepGUIEnvironment")
        result = await self.environment.collect()
        if result.get("scoring_status") != "pending" or result.get("rewards") is not None:
            raise ValueError("provider collection must not assign a score")
        output = self.trial_paths.verifier_dir
        output.mkdir(parents=True, exist_ok=True)
        receipt = {
            "scoring_status": "pending",
            "rewards": None,
            "report_present": result.get("report_present") is True,
            "report_sha256": result.get("report_sha256"),
            "coverage_present": result.get("coverage_present") is True,
            "coverage_sha256": result.get("coverage_sha256"),
            "instance_id": self.environment.instance_id,
        }
        (output / "pending.json").write_text(
            json.dumps(receipt, indent=2, sort_keys=True) + "\n", encoding="utf-8")
        if receipt["report_present"]:
            source = self.environment.session / "qa_report.html"
            expected = source.resolve()
            reported = Path(result["report_path"]).resolve()
            if (source.is_symlink() or reported != expected or not expected.is_file()
                    or hashlib.sha256(expected.read_bytes()).hexdigest() != receipt["report_sha256"]):
                raise ValueError("provider report path does not match this session")
            shutil.copyfile(expected, output / "qa_report.html")
        if receipt["coverage_present"]:
            source = self.environment.session / "coverage.html"
            expected = source.resolve()
            reported = Path(result["coverage_path"]).resolve()
            if (source.is_symlink() or reported != expected or not expected.is_file()
                    or hashlib.sha256(expected.read_bytes()).hexdigest() != receipt["coverage_sha256"]):
                raise ValueError("provider coverage path does not match this session")
            shutil.copyfile(expected, output / "coverage.html")
        return VerifierResult(rewards=None)
