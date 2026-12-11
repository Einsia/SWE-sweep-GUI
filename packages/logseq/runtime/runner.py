#!/usr/bin/env python3
"""Run a staged SWESweepGUI Harbor trial and judge its collected report."""

from __future__ import annotations

import argparse
import asyncio
from collections import defaultdict
import json
import math
from pathlib import Path
import re
import signal
import subprocess
import sys


BUNDLE = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(BUNDLE))

from harbor.job import Job
from harbor.models.job.config import JobConfig
from harbor.models.task.task import Task

from runtime.harbor_adapter import (
    APPS, DEFAULT_PROVIDER_PYTHON, provider_call, read_staged_session,
    terminate_process_group,
)
from runtime.timing import AGENT_TIMEOUT_SECONDS, GATE_POLL_SECONDS
from runtime.backends import BACKENDS, normalize_backend, validate_effort
from runtime.environment.network import logseq_service_budget


MODES = ("smoke", "model")
CONFIG_DIR = "harbor"
MODEL_AGENT = "runtime.agent:SWESweepGUICodexAgent"


class CollectionJob(Job):
    """Keep Harbor's trial lifecycle while suppressing unreviewed numeric metrics."""

    @staticmethod
    async def _resolve_metrics(config, task_configs):
        del config, task_configs
        return defaultdict(list)

    def _update_metric_display(self, event, loading_progress, loading_progress_task):
        # Harbor's progress display assumes at least one numeric metric.
        del event, loading_progress, loading_progress_task


def validated_run_label(label: str | None) -> str | None:
    if label is not None and not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_-]{0,49}", label):
        raise ValueError("--run-label must be 1-50 letters, digits, underscores or hyphens")
    return label


def config_path(session: Path, mode: str, run_label: str | None = None) -> Path:
    label = validated_run_label(run_label)
    suffix = f".{label}" if label else ""
    return session / CONFIG_DIR / f"{mode}{suffix}.job.json"


def make_config(session: Path, readiness: dict, mode: str,
                provider_python: str, provider_env_file: str | None,
                model_name: str | None = None,
                reasoning_effort: str | None = None,
                run_label: str | None = None, agent_backend: str = "codex") -> JobConfig:
    agent_backend = normalize_backend(agent_backend)
    if mode not in MODES:
        raise ValueError(f"unsupported run mode: {mode}")
    app = readiness["app"]
    label = validated_run_label(run_label)
    task_dir = BUNDLE / "tasks" / app
    Task(task_dir)  # Validate the local Harbor package before making a run config.
    agent = {
        "import_path": (
            "runtime.harbor_adapter:SWESweepGUISmokeAgent" if mode == "smoke"
            else MODEL_AGENT
        ),
        "override_timeout_sec": float(AGENT_TIMEOUT_SECONDS),
    }
    if mode == "model":
        reasoning_effort = validate_effort(agent_backend, reasoning_effort)
        if not model_name:
            raise ValueError("model name must be explicit")
        agent["model_name"] = model_name
        agent["kwargs"] = {"reasoning_effort": reasoning_effort, "backend": agent_backend}
    return JobConfig.model_validate({
        "job_name": f"swe-sweep-gui-{app}-{mode}-{session.name}" + (f"-{label}" if label else ""),
        "jobs_dir": str(session / "harbor_jobs"),
        "n_attempts": 1,
        "n_concurrent_trials": 1,
        "agents": [agent],
        "tasks": [{"path": str(task_dir)}],
        "environment": {
            "import_path": "runtime.harbor_adapter:SWESweepGUIEnvironment",
            "delete": False,
            "kwargs": {
                "app": app,
                "owner": readiness["owner"],
                "stage_session": str(session),
                "provider_python": provider_python,
                "provider_env_file": provider_env_file,
            },
        },
        "verifier": {
            "import_path": "runtime.harbor_adapter:CollectionVerifier",
            "override_timeout_sec": 1200.0,
        },
    })


def prepare(args: argparse.Namespace) -> dict:
    session, readiness = read_staged_session(args.session, app=args.app)
    label = validated_run_label(getattr(args, "run_label", None))
    config_dir = session / CONFIG_DIR
    config_dir.mkdir(exist_ok=True)
    paths = {}
    for mode in MODES:
        config = make_config(
            session, readiness, mode, args.provider_python,
            args.env_file, args.model_name, args.reasoning_effort,
            label,
            agent_backend=getattr(args, "agent", "codex"),
        )
        path = config_path(session, mode, label)
        content = config.model_dump_json(indent=2) + "\n"
        if path.exists() and path.read_text(encoding="utf-8") != content:
            raise FileExistsError(f"existing Harbor config differs; review it before replacing: {path}")
        if not path.exists():
            path.write_text(content, encoding="utf-8")
        paths[mode] = str(path)
    return {"session": str(session), "app": readiness["app"],
            "instance_id": readiness["instance_id"], "configs": paths,
            "run_label": label,
            "model_run_requires_explicit_mode": True}


def read_config(session: Path, mode: str, run_label: str | None = None) -> JobConfig:
    label = validated_run_label(run_label)
    path = config_path(session, mode, label)
    config = JobConfig.model_validate_json(path.read_text(encoding="utf-8"))
    _, readiness = read_staged_session(session)
    expected_smoke = "runtime.harbor_adapter:SWESweepGUISmokeAgent"
    selected_agent = config.agents[0] if len(config.agents) == 1 else None
    if selected_agent is not None and mode == "model":
        validate_effort(normalize_backend(selected_agent.kwargs.get("backend", "codex")),
                        selected_agent.kwargs.get("reasoning_effort"))
    if (selected_agent is None
            or (mode == "smoke" and selected_agent.import_path != expected_smoke)
            or (mode == "model" and (selected_agent.import_path != MODEL_AGENT
                                       or not selected_agent.model_name))
            or len(config.tasks) != 1
            or config.tasks[0].path != BUNDLE / "tasks" / readiness["app"]
            or config.environment.import_path != "runtime.harbor_adapter:SWESweepGUIEnvironment"
            or config.verifier.import_path != "runtime.harbor_adapter:CollectionVerifier"
            or config.environment.kwargs.get("stage_session") != str(session)
            or config.environment.kwargs.get("app") != readiness["app"]
            or config.environment.kwargs.get("owner") != readiness["owner"]
            or config.job_name != f"swe-sweep-gui-{readiness['app']}-{mode}-{session.name}" + (f"-{label}" if label else "")
            or config.jobs_dir != session / "harbor_jobs"
            or config.n_attempts != 1 or config.n_concurrent_trials != 1
            or config.environment.delete is not False):
        raise ValueError("Harbor config does not match the staged session and requested mode")
    return config


def service_budget(config: JobConfig) -> dict:
    """Resolve the same phase timeouts Harbor applies to this exact trial."""
    if len(config.agents) != 1 or len(config.tasks) != 1:
        raise ValueError("Service budget requires exactly one agent and task")
    task = Task(config.tasks[0].path)

    def timeout(phase: str) -> float:
        settings = config.agents[0] if phase == "agent" else config.verifier
        base = settings.override_timeout_sec or getattr(task.config, phase).timeout_sec
        maximum = settings.max_timeout_sec or float("inf")
        multiplier = getattr(config, phase + "_timeout_multiplier")
        if multiplier is None:
            multiplier = config.timeout_multiplier
        if (isinstance(base, bool) or not isinstance(base, (int, float))
                or not math.isfinite(base) or base <= 0
                or isinstance(maximum, bool) or not isinstance(maximum, (int, float))
                or math.isnan(maximum) or maximum <= 0
                or isinstance(multiplier, bool) or not isinstance(multiplier, (int, float))
                or not math.isfinite(multiplier) or multiplier <= 0):
            raise ValueError(f"{phase} timeout and multiplier must define a finite positive budget")
        return min(base, maximum) * multiplier

    return logseq_service_budget(timeout("agent"), timeout("verifier"))


class ProviderBridge:
    def __init__(self, process: asyncio.subprocess.Process):
        self.process = process
        self.lock = asyncio.Lock()
        self.protocol_ok = True

    async def call(self, action: str, **kwargs):
        async with self.lock:
            for attempt in range(3):
                try:
                    self.process.stdin.write((json.dumps({"action": action, **kwargs}) + "\n").encode())
                    await self.process.stdin.drain()
                    line = await self.process.stdout.readline()
                    if not line:
                        raise RuntimeError("provider bridge exited before replying")
                    reply = json.loads(line)
                    if not isinstance(reply, dict):
                        raise ValueError("provider bridge returned invalid reply")
                except BaseException:
                    # A cancelled read leaves an unknown reply in the stream.
                    self.protocol_ok = False
                    raise
                if reply.get("ok"):
                    return reply.get("result")
                # Only idempotent, identity-checked operations may be retried.
                if (action not in {"pending", "verify", "approve"}
                        or reply.get("retryable") is not True or attempt == 2):
                    raise RuntimeError(f"provider {action} failed: {reply.get('error')}")
                await asyncio.sleep((1, 3)[attempt])

    async def close(self):
        try:
            if self.process.returncode is None and self.protocol_ok:
                try:
                    await asyncio.wait_for(self.call("quit"), timeout=3)
                    await asyncio.wait_for(self.process.wait(), timeout=3)
                except (RuntimeError, ValueError, OSError, TimeoutError):
                    pass
        finally:
            await terminate_process_group(self.process)


async def open_bridge(session: Path, config: JobConfig, args: argparse.Namespace) -> ProviderBridge:
    model = config.agents[0]
    provider_python = args.provider_python or config.environment.kwargs.get("provider_python") or DEFAULT_PROVIDER_PYTHON
    env_file = args.env_file or config.environment.kwargs.get("provider_env_file")
    argv = [str(provider_python), str(BUNDLE / "runtime/provider_bridge.py"),
            "--session", str(session), "--provider-config", str(args.provider_config),
            "--api-key-file", str(args.api_key_file), "--model-name", model.model_name,
            "--reasoning-effort", model.kwargs.get("reasoning_effort", ""),
            "--agent", normalize_backend(model.kwargs.get("backend", "codex"))]
    if env_file:
        argv += ["--env-file", str(env_file)]
    process = await asyncio.create_subprocess_exec(
        *argv, stdin=asyncio.subprocess.PIPE, stdout=asyncio.subprocess.PIPE,
        stderr=asyncio.subprocess.PIPE, start_new_session=True)
    try:
        line = await process.stdout.readline()
        if not line or json.loads(line) != {"ready": True}:
            raise RuntimeError("provider bridge did not signal ready; see provider logs")
    except BaseException:
        await terminate_process_group(process)
        raise
    return ProviderBridge(process)


async def _gate_monitor(bridge: ProviderBridge, trial: asyncio.Task) -> None:
    while not trial.done():
        for item in await bridge.call("pending"):
            await bridge.call("verify")
            await bridge.call("approve", item=item)
        await asyncio.sleep(GATE_POLL_SECONDS)


async def run_job(args: argparse.Namespace) -> dict:
    session, readiness = read_staged_session(args.session)
    label = validated_run_label(getattr(args, "run_label", None))
    config = read_config(session, args.mode, label)
    if args.mode == "model":
        if not args.provider_config or not args.api_key_file:
            raise ValueError("model run requires --provider-config and --api-key-file")
        bridge = await open_bridge(session, config, args)
        trial = monitor = None
        try:
            budget = service_budget(config)
            job = await CollectionJob.create(config)
            await bridge.call("verify",
                              minimum_remaining_seconds=budget["minimum_remaining_seconds"])
            trial = asyncio.create_task(job.run())
            monitor = asyncio.create_task(_gate_monitor(bridge, trial))
            done, _ = await asyncio.wait((trial, monitor), return_when=asyncio.FIRST_COMPLETED)
            if monitor in done:
                trial.cancel()
                try:
                    await asyncio.wait_for(trial, timeout=10)
                except (asyncio.CancelledError, TimeoutError):
                    pass
                monitor.result()
                raise RuntimeError("network gate monitor stopped before trial completed")
            monitor.cancel()
            try:
                await monitor
            except asyncio.CancelledError:
                pass
            result = trial.result()
        finally:
            for task in (trial, monitor):
                if task is not None and not task.done():
                    task.cancel()
            remaining = [task for task in (trial, monitor) if task is not None]
            if remaining:
                await asyncio.gather(*remaining, return_exceptions=True)
            await bridge.close()
    else:
        job = await CollectionJob.create(config)
        result = await job.run()
    return {"session": str(session), "app": readiness["app"],
            "mode": args.mode, "run_label": label, "job_dir": str(job.job_dir),
            "result": result.model_dump(mode="json")}


async def network_action(args: argparse.Namespace) -> dict:
    session, readiness = read_staged_session(args.session)
    config = read_config(session, "model", args.run_label)
    bridge = await open_bridge(session, config, args)
    try:
        if args.action == "seal-network":
            result = await bridge.call("seal", service_seconds=service_budget(config)["service_seconds"])
        else:
            result = await bridge.call("verify")
    finally:
        await bridge.close()
    return {"session": str(session), "app": readiness["app"], "network": result}


def judge(args: argparse.Namespace) -> dict:
    session, readiness = read_staged_session(args.session, allow_cleaned=True)
    report = session / "qa_report.html"
    if report.is_symlink() or not report.is_file() or report.stat().st_size == 0:
        raise ValueError("collected nonempty qa_report.html is required")
    collected = json.loads((session / "collection.json").read_text(encoding="utf-8"))
    if collected.get("report_sha256") is None or collected.get("report_path") != str(report):
        raise ValueError("report must match the collection receipt")
    import hashlib
    if hashlib.sha256(report.read_bytes()).hexdigest() != collected["report_sha256"]:
        raise ValueError("collected report hash changed")
    command = args.judge_command
    if not command or command[0] != "--" or "{prompt}" not in command or "{answer}" not in command:
        raise ValueError("judge command must follow -- and contain {prompt} and {answer} argv")
    output = args.output_dir or session / "evaluation"
    invocation = [sys.executable, str(BUNDLE / "runtime" / "judge" / "score.py"), "run",
                  "--task", str(BUNDLE / "tasks" / readiness["app"]),
                  "--report", str(report), "--output-dir", str(output),
                  "--", *command[1:]]
    subprocess.run(invocation, check=True)
    return json.loads((output / "score.json").read_text(encoding="utf-8"))


async def provider_action(args: argparse.Namespace) -> dict:
    if args.action == "stop":
        await provider_call(
            "collect", session=args.session,
            provider_python=args.provider_python,
            provider_env_file=args.env_file)
    return await provider_call(
        args.action, session=args.session,
        provider_python=args.provider_python,
        provider_env_file=args.env_file,
        app=getattr(args, "app", None), owner=getattr(args, "owner", None),
        agent=getattr(args, "agent", None),
        allow_missing_report=getattr(args, "allow_missing_report", False),
    )


def parser() -> argparse.ArgumentParser:
    cli = argparse.ArgumentParser(
        description="SWESweepGUI native EC2 staging and Harbor runner; no model runs without `run --mode model`.")
    sub = cli.add_subparsers(dest="action", required=True)
    for action in ("stage", "status", "smoke", "install-agent", "collect", "stop", "resume", "cleanup"):
        command = sub.add_parser(action)
        command.add_argument("--session", type=Path, required=True)
        command.add_argument("--provider-python", default=DEFAULT_PROVIDER_PYTHON)
        command.add_argument("--env-file")
        if action == "install-agent":
            command.add_argument("--agent", choices=BACKENDS, default="codex")
        if action == "stage":
            command.add_argument("--app", choices=sorted(APPS), required=True)
            command.add_argument("--owner")
        if action == "cleanup":
            command.add_argument("--allow-missing-report", action="store_true")
    command = sub.add_parser("prepare", help="Write reviewable smoke and model JobConfig files; do not run either")
    command.add_argument("--session", type=Path, required=True)
    command.add_argument("--app", choices=sorted(APPS))
    command.add_argument("--provider-python", default=DEFAULT_PROVIDER_PYTHON)
    command.add_argument("--env-file")
    command.add_argument("--model-name", required=True)
    command.add_argument("--reasoning-effort", default="")
    command.add_argument("--agent", choices=BACKENDS, default="codex")
    command.add_argument("--run-label", help="Unique label for a new run on this staged session")
    command = sub.add_parser("harbor-config", help="Print an existing prepared Harbor JobConfig")
    command.add_argument("--session", type=Path, required=True)
    command.add_argument("--mode", choices=MODES, required=True)
    command.add_argument("--run-label")
    command = sub.add_parser("run", help="Execute one prepared Harbor trial; model mode is explicit")
    command.add_argument("--session", type=Path, required=True)
    command.add_argument("--mode", choices=MODES, required=True)
    command.add_argument("--run-label")
    command.add_argument("--provider-config", type=Path)
    command.add_argument("--api-key-file", type=Path)
    command.add_argument("--provider-python")
    command.add_argument("--env-file", type=Path)
    for action in ("seal-network", "verify-network"):
        command = sub.add_parser(action)
        command.add_argument("--session", type=Path, required=True)
        command.add_argument("--run-label")
        command.add_argument("--provider-config", type=Path, required=True)
        command.add_argument("--api-key-file", type=Path, required=True)
        command.add_argument("--provider-python")
        command.add_argument("--env-file", type=Path)
    command = sub.add_parser("judge", help="Judge a collected report on the control host")
    command.add_argument("--session", type=Path, required=True)
    command.add_argument("--output-dir", type=Path)
    command.add_argument("judge_command", nargs=argparse.REMAINDER,
                         help="-- COMMAND {prompt} {answer}; runs only on the control host")
    return cli


def main() -> int:
    args = parser().parse_args()
    if args.action == "prepare":
        result = prepare(args)
    elif args.action == "harbor-config":
        session, _ = read_staged_session(args.session)
        result = read_config(session, args.mode, args.run_label).model_dump(mode="json")
    elif args.action == "run":
        result = asyncio.run(interruptible(run_job(args)))
    elif args.action in ("seal-network", "verify-network"):
        result = asyncio.run(interruptible(network_action(args)))
    elif args.action == "judge":
        result = judge(args)
    else:
        result = asyncio.run(interruptible(provider_action(args)))
    print(json.dumps(result, indent=2, sort_keys=True))
    if args.action == "run" and result["result"]["stats"]["n_errored_trials"]:
        return 1
    return 0


async def interruptible(operation):
    """Allow controller TERM and terminal HUP to unwind owned child sessions."""
    loop = asyncio.get_running_loop()
    task = asyncio.create_task(operation)
    received = None

    def cancel(signum):
        nonlocal received
        if received is None:
            received = signum
            task.cancel()

    signals = (signal.SIGTERM, signal.SIGINT, signal.SIGHUP)
    for sig in signals:
        loop.add_signal_handler(sig, cancel, sig)
    try:
        return await task
    except asyncio.CancelledError:
        if received is not None:
            raise SystemExit(128 + received)
        raise
    finally:
        for sig in signals:
            loop.remove_signal_handler(sig)


if __name__ == "__main__":
    raise SystemExit(main())
