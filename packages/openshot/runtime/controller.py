"""Own each fresh SWESweepGUI VM from staging through local judging."""

from __future__ import annotations

from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import datetime, timezone
import importlib
import json
import os
from pathlib import Path
import re
import shlex
import signal
import subprocess
import sys
import threading
import time
from typing import Callable
from urllib.parse import urlsplit

from .acceptance import assess
from .backends import normalize_backend, validate_effort, load_provider
from .judge.score import BUG_HEADING, parse_answer, task_reference
from runtime.timing import MODEL_STAGE_TIMEOUT_SECONDS


ROOT = Path(__file__).resolve().parents[1]
APPS = ("openshot",)
RUNNER = ROOT / "runtime" / "runner.py"
FLEET = ROOT / "runtime" / "fleet.py"
JUDGE_CLIENT = ROOT / "runtime" / "judge" / "client.py"
RESOURCE_FINALIZER_STEPS = frozenset(("stop", "stop-failed-stage", "stop-guest-only", "cleanup", "resource-review"))


def utc() -> str:
    return datetime.now(timezone.utc).isoformat()


def save(path: Path, value: object) -> None:
    temporary = path.with_name(path.name + ".tmp")
    temporary.write_text(json.dumps(value, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    temporary.replace(path)


def reference_count(app: str) -> int:
    manifest = json.loads((ROOT / "tasks" / app / "manifest.json").read_text(encoding="utf-8"))
    total = manifest["reference_count"]
    if type(total) is not int or total <= 0:
        raise ValueError(f"task {app} has an invalid reference count")
    return total


def verified_stop_receipt(session: Path, name: str) -> str:
    binding = json.loads((session / "fleet.json").read_text(encoding="utf-8"))
    receipt = json.loads((session / f"{name}.json").read_text(encoding="utf-8"))
    volumes = receipt.get("volumes")
    bound_volumes = binding.get("volume_ids")
    if (receipt.get("session") != str(session)
            or receipt.get("instance_id") != binding.get("instance_id")
            or receipt.get("instance_state") != "stopped"
            or receipt.get("stop_complete") is not True
            or not isinstance(bound_volumes, dict)
            or len(bound_volumes) != 2
            or not isinstance(volumes, list)
            or len(volumes) != len(bound_volumes)
            or {item.get("device"): item.get("volume_id") for item in volumes
                if isinstance(item, dict) and item.get("state") == "in-use"
                and item.get("attachment") == {"instance_id": binding.get("instance_id"),
                                                "device": item.get("device"), "state": "attached"}} != bound_volumes):
        raise ValueError("stop receipt does not prove the exact instance and volumes were preserved")
    method = receipt.get("stop_method")
    if method not in {"guest_shutdown", "ec2_fallback", "ec2_recovery", "already_stopped", "already_stopping"}:
        raise ValueError("stop receipt has no recognized shutdown method")
    return method


def require_external(path: Path, label: str) -> Path:
    package = ROOT.resolve()
    boundary = next((candidate for candidate in (package, *package.parents)
                     if (candidate / ".git").is_file()
                     or (candidate / ".git" / "HEAD").is_file()
                     or ((candidate / "asset-files.json").is_file()
                         and (candidate / "packages").is_dir())), package)
    resolved = path.expanduser().resolve()
    if resolved.is_relative_to(boundary):
        raise ValueError(f"{label} must be outside the checkout")
    return resolved


def _required_file(config_dir: Path, raw: object, label: str) -> Path:
    if not isinstance(raw, str) or not raw.strip():
        raise ValueError(f"{label} must be a path")
    path = Path(raw).expanduser()
    if not path.is_absolute():
        path = config_dir / path
    path = require_external(path, label)
    if not path.is_file():
        raise ValueError(f"{label} file is missing")
    return path


def load_config(path: Path, backend_override: str | None = None) -> dict:
    path = require_external(path, "run configuration")
    raw = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(raw, dict):
        raise ValueError("config must be a JSON object")
    tasks = raw.get("tasks")
    if not isinstance(tasks, list) or not tasks or len(set(tasks)) != len(tasks) or any(t not in APPS for t in tasks):
        raise ValueError("tasks must be distinct supported software IDs")
    config = {"tasks": tasks}
    if not isinstance(raw.get("agent"), dict):
        raise ValueError("agent must be an object")
    selected_backend = normalize_backend(backend_override if backend_override is not None
                                         else raw["agent"].get("backend", "codex"))
    for section, fields in (("aws", ("env_file",)),
                            ("agent", ("model", "reasoning_effort", "provider_config", "api_key_file")),
                            ("judge", ("model", "reasoning_effort", "provider_config", "api_key_file"))):
        item = raw.get(section)
        if not isinstance(item, dict):
            raise ValueError(f"{section} must be an object")
        config[section] = dict(item)
        if section == "agent":
            config[section]["backend"] = selected_backend
        for field in fields:
            if section == "agent" and field == "reasoning_effort" and selected_backend == "claude-code":
                config[section][field] = validate_effort(selected_backend, item.get(field))
                continue
            if field.endswith("_file") or field == "provider_config":
                config[section][field] = str(_required_file(path.parent, item.get(field), f"{section}.{field}"))
            elif not isinstance(item.get(field), str) or not item[field].strip():
                raise ValueError(f"{section}.{field} must be nonempty text")
            elif (item[field].strip().lower() in {"placeholder", "your-model", "your-model-name", "model-name", "..."}
                  or item[field].lower().startswith(("your-", "replace-", "replace_"))):
                raise ValueError(f"{section}.{field} must select a real value")
    for section in ("agent", "judge"):
        model_pattern = (r"[A-Za-z0-9][A-Za-z0-9._/:@+\[\]-]*"
                         if section == "agent" and selected_backend == "claude-code"
                         else r"[A-Za-z0-9][A-Za-z0-9._/-]*")
        if not re.fullmatch(model_pattern, config[section]["model"]):
            raise ValueError(f"{section}.model has invalid syntax")
        validate_effort(selected_backend if section == "agent" else "codex",
                        config[section]["reasoning_effort"])
    judge = config["judge"]
    judge.setdefault("timeout_seconds", 600)
    judge.setdefault("max_attempts", 3)
    if type(judge["timeout_seconds"]) is not int or judge["timeout_seconds"] < 1:
        raise ValueError("judge.timeout_seconds must be positive")
    if type(judge["max_attempts"]) is not int or not 1 <= judge["max_attempts"] <= 10:
        raise ValueError("judge.max_attempts must be 1-10")
    execution = raw.get("execution", {})
    if not isinstance(execution, dict):
        raise ValueError("execution must be an object")
    execution = {"max_parallel": execution.get("max_parallel", 1),
                 "on_finish": execution.get("on_finish", "stop")}
    if type(execution["max_parallel"]) is not int or not 1 <= execution["max_parallel"] <= len(tasks):
        raise ValueError("execution.max_parallel must be 1 through task count")
    if execution["on_finish"] != "stop":
        raise ValueError("execution.on_finish must be stop (preserve the instance and volumes)")
    config["execution"] = execution
    config["config_path"] = str(path)
    if not RUNNER.is_file() or not FLEET.is_file() or not JUDGE_CLIENT.is_file():
        raise ValueError("package runner, fleet, or Judge client is missing")
    for app in tasks:
        for name in ("system.md", "instruction.md", "report_template.html", "reference/report.md"):
            if not (ROOT / "tasks" / app / name).is_file():
                raise ValueError(f"task {app} is missing {name}")
    return config


def validate_output(path: Path) -> Path:
    output = path.expanduser().absolute()
    if output.is_symlink() or output.exists():
        raise FileExistsError("output directory must be fresh and not a symlink")
    require_external(output, "output directory")
    if not output.parent.is_dir():
        raise ValueError("output parent directory does not exist")
    return output


def preflight(config: dict) -> dict:
    """Validate the release and local inputs without contacting AWS or a model."""
    if sys.version_info < (3, 12):
        raise ValueError("controller requires Python 3.12 or newer")
    for module in ("harbor", "boto3", "requests", "aiohttp"):
        try:
            importlib.import_module(module)
        except ImportError as error:
            raise ValueError(f"required local dependency is missing: {module}") from error
    from runtime.metadata import load_metadata
    metadata = load_metadata(ROOT)
    if set(metadata["task_reference_counts"]) != set(APPS):
        raise ValueError("package task counts do not match its task files")
    for app in APPS:
        task = ROOT / "tasks" / app
        manifest = json.loads((task / "manifest.json").read_text(encoding="utf-8"))
        if (manifest.get("task_id") != app or
                manifest.get("reference_count") != metadata["task_reference_counts"][app]):
            raise ValueError(f"task {app} manifest differs from package metadata")
        for relative in ("system.md", "instruction.md", "report_template.html",
                         "reference/report.md", "software/manuals.tar.gz",
                         "software/app.json", "task.toml"):
            if not (task / relative).is_file():
                raise ValueError(f"task {app} is missing {relative}")
    if not (ROOT / "runtime" / "judge" / "prompt.md").is_file():
        raise ValueError("judge prompt is missing")
    import tomllib
    for section in ("agent", "judge"):
        item = config[section]
        provider = load_provider(Path(item["provider_config"]), item.get("backend", "codex") if section == "agent" else "codex")
        if section == "agent" and provider.get("disable_thinking") and item.get("reasoning_effort"):
            raise ValueError("agent.reasoning_effort conflicts with anthropic.disable_thinking")
        key_path = Path(item["api_key_file"])
        key = key_path.read_text(encoding="utf-8").strip()
        if not key or any(ch.isspace() for ch in key) or key.lower().startswith(("replace", "your-", "placeholder")):
            raise ValueError(f"{section}.api_key_file does not contain one key")
    env_values = {}
    for raw in Path(config["aws"]["env_file"]).read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if line.startswith("export "):
            line = line[7:].strip()
        if not line or line.startswith("#"):
            continue
        if "=" not in line:
            raise ValueError("aws.env_file has an invalid setting")
        name, value = line.split("=", 1)
        if not re.fullmatch(r"[A-Z][A-Z0-9_]*", name):
            raise ValueError("aws.env_file has an invalid setting name")
        parts = shlex.split(value, comments=True)
        if len(parts) != 1:
            raise ValueError(f"aws.env_file has an invalid scalar setting: {name}")
        env_values[name] = parts[0]
    effective = {**env_values, **{key: value for key, value in os.environ.items() if value}}
    for name in ("AWS_PROFILE", "AWS_KEY_NAME", "SWE_GUI_CLIENT_PASSWORD"):
        value = effective.get(name, "")
        if value.upper().startswith(("REPLACE", "YOUR_", "YOUR-")):
            raise ValueError(f"{name} still has a placeholder value")
    for name, prefix in (("AWS_SUBNET_ID", "subnet-"), ("AWS_SECURITY_GROUP_ID", "sg-")):
        value = effective.get(name, "")
        if not value.startswith(prefix) or "REPLACE" in value.upper():
            raise ValueError(f"{name} is missing or has placeholder value")
    region = effective.get("AWS_REGION", "us-west-2")
    image = effective.get("AWS_IMAGE_ID", "")
    if not re.fullmatch(r"ami-[0-9a-f]{8,17}", image):
        raise ValueError("AWS_IMAGE_ID must identify an AMI")
    if not re.fullmatch(r"[a-z]{2}-[a-z]+-\d+", region):
        raise ValueError("AWS_REGION must name an AWS region")
    if not (effective.get("AWS_KEY_NAME") or effective.get("AWS_SSH_PUBLIC_KEY_FILE")):
        raise ValueError("AWS_KEY_NAME or AWS_SSH_PUBLIC_KEY_FILE is required for direct SSH")
    if effective.get("AWS_IMAGE_VALIDATION", "tag") not in ("tag", "guest"):
        raise ValueError("AWS_IMAGE_VALIDATION must be tag or guest")
    if effective.get("AWS_SSH_PUBLIC_KEY_FILE"):
        from runtime.fleet import configured_public_key
        configured_public_key(effective)
    ssh_key = effective.get("AWS_SSH_PRIVATE_KEY")
    if not ssh_key or "REPLACE" in ssh_key.upper() or not Path(ssh_key).expanduser().is_file():
        raise ValueError("configured SSH private key is missing")
    require_external(Path(ssh_key), "SSH private key")
    return {"package_tasks": len(APPS), "cloud_or_model_calls": False}


class CommandDriver:
    def __call__(self, name: str, argv: list[str], directory: Path, timeout: int,
                 cancelled: threading.Event, *, finalizer: bool = False) -> dict:
        logs = directory / "logs"
        logs.mkdir(exist_ok=True)
        started = utc()
        with (logs / f"{name}.stdout.log").open("xb") as stdout, (logs / f"{name}.stderr.log").open("xb") as stderr:
            if cancelled.is_set() and not finalizer:
                return {"name": name, "ok": False, "cancelled": True, "started_at": started, "finished_at": utc()}
            process = subprocess.Popen(argv, cwd=ROOT, stdin=subprocess.DEVNULL,
                                       stdout=stdout, stderr=stderr, start_new_session=True)
            deadline = time.monotonic() + timeout
            timed_out = False
            interrupted = False
            def terminate() -> None:
                # The leader may have exited while its children still hold the
                # process group. Always signal the owned group, even then.
                try:
                    os.killpg(process.pid, signal.SIGTERM)
                except ProcessLookupError:
                    pass
                try:
                    process.wait(timeout=15)
                except subprocess.TimeoutExpired:
                    pass
                finally:
                    try:
                        os.killpg(process.pid, signal.SIGKILL)
                    except ProcessLookupError:
                        pass
                    process.wait(timeout=10)
            try:
                while process.poll() is None:
                    if cancelled.is_set() and not finalizer:
                        interrupted = True
                        break
                    if time.monotonic() >= deadline:
                        timed_out = True
                        break
                    time.sleep(0.2)
                if interrupted or timed_out:
                    terminate()
                return {"name": name, "ok": process.wait() == 0 and not timed_out and not interrupted,
                        "returncode": process.returncode, "timed_out": timed_out,
                        "cancelled": interrupted, "started_at": started, "finished_at": utc()}
            finally:
                terminate()


class Controller:
    def __init__(self, config: dict, output: Path,
                 driver: Callable | None = None, cancelled: threading.Event | None = None):
        self.config = config
        self.output = output
        self.driver = driver or CommandDriver()
        self.cancelled = cancelled or threading.Event()
        self.reference_totals = {app: reference_count(app) for app in config["tasks"]}

    def _record_score(self, state: dict) -> None:
        """Publish one authoritative result, including failed and unstarted tasks."""
        total = self.reference_totals[state["app"]]
        hits = state["score"]["hits"] if state["status"] == "completed" else 0
        score = {"hits": hits, "total": total, "score": hits, "coverage": hits / total}
        if state["status"] == "completed" and "reference_results" in state["judge_score"]:
            score["reference_results"] = state["judge_score"]["reference_results"]
        state["score"] = score
        state["reward"] = score["coverage"]
        directory = Path(state["directory"])
        evaluation = directory / "evaluation"
        evaluation.mkdir(exist_ok=True)
        # Failed tasks retain zero in the benchmark aggregate. A validated
        # Judge result remains separate in judge-score.json and judge_score,
        # including when only resource finalization failed.
        save(evaluation / "score.json", score)
        save(evaluation / "reward.json", {"reward": score["coverage"]})
        save(directory / "status.json", state)

    @staticmethod
    def _task_summary(state: dict) -> dict:
        directory = Path(state["directory"])
        failed = [step for step in state["steps"] if not step.get("ok")]
        failure_stage = None
        if state["status"] != "completed":
            failure_stage = (failed[0]["name"] if failed else state.get("failure_stage") or
                             ("cancelled" if state.get("cancelled") else "acceptance"))
        result = {"status": state["status"], "accepted": state["accepted"],
                  "judge_ok": state["judge_ok"],
                  "instance_stopped": state.get("instance_stopped", False),
                  "stop_method": state.get("stop_method"),
                  "closure_review_required": state.get("closure_review_required", True),
                  "failure_stage": failure_stage, "failed_steps": failed,
                  "failure_reasons": state.get("failure_reasons", []),
                  "report_path": str(directory / "session/qa_report.html")
                      if (directory / "session/qa_report.html").is_file() else None,
                  "acceptance_path": str(directory / "acceptance.json")
                      if (directory / "acceptance.json").is_file() else None,
                  "status_path": str(directory / "status.json"),
                  "score_path": str(directory / "evaluation/score.json"),
                  "reward_path": str(directory / "evaluation/reward.json"),
                  "score": state["score"], "reward": state["reward"],
                  "judge_score": state.get("judge_score"),
                  "judge_score_path": str(directory / "evaluation/judge-score.json")
                      if (directory / "evaluation/judge-score.json").is_file() else None}
        if state.get("error_type"):
            result["error_type"] = state["error_type"]
        return result

    def _aggregate(self, summary: dict) -> None:
        # All configured tasks remain in G, including cancelled queued tasks.
        hits = sum(item["score"]["hits"] for item in summary["tasks"].values())
        total = sum(self.reference_totals.values())
        score = {"hits": hits, "total": total, "score": hits, "coverage": hits / total}
        summary["score"] = score
        summary["reward"] = score["coverage"]
        save(self.output / "score.json", score)
        save(self.output / "reward.json", {"reward": score["coverage"]})
        save(self.output / "summary.json", summary)

    def _start_summary(self) -> dict:
        self.output.mkdir(mode=0o700)
        summary = {"started_at": utc(), "output": str(self.output),
                   "selected_tasks": list(self.config["tasks"]),
                   "scope": "full_benchmark" if set(self.config["tasks"]) == set(APPS) else "selected_subset",
                   "tasks": {}, "status": "running"}
        for app, total in self.reference_totals.items():
            summary["tasks"][app] = {"status": "pending", "accepted": False, "judge_ok": False,
                "score": {"hits": 0, "total": total, "score": 0, "coverage": 0.0}, "reward": 0.0}
        self._aggregate(summary)
        return summary

    def preflight_failed(self, error: Exception) -> dict:
        """Record a configured run that failed before any VM could be started."""
        summary = self._start_summary()
        for app in self.config["tasks"]:
            directory = self.output / app
            directory.mkdir(mode=0o700)
            state = {"app": app, "directory": str(directory), "status": "needs_attention",
                     "steps": [], "accepted": False, "judge_ok": False, "resource_created": False,
                     "failure_stage": "preflight", "failure_reasons": [str(error)],
                     "error_type": type(error).__name__, "finished_at": utc()}
            self._record_score(state)
            summary["tasks"][app] = self._task_summary(state)
        summary.update(status="needs_attention", finished_at=utc())
        self._aggregate(summary)
        return summary

    def _call(self, state: dict, name: str, argv: list[str], timeout: int,
              *, finalizer: bool = False) -> bool:
        directory = Path(state["directory"])
        state["status"] = name
        save(directory / "status.json", state)
        try:
            step = self.driver(name, argv, directory, timeout, self.cancelled, finalizer=finalizer)
        except Exception as error:
            step = {"name": name, "ok": False, "error_type": type(error).__name__,
                    "started_at": utc(), "finished_at": utc()}
        state["steps"].append(step)
        save(directory / "status.json", state)
        return step.get("ok") is True

    @staticmethod
    def _reply(directory: Path, name: str) -> dict:
        path = directory / "logs" / f"{name}.stdout.log"
        reply = json.loads(path.read_text(encoding="utf-8"))
        if not isinstance(reply, dict):
            raise ValueError(f"{name} reply must be a JSON object")
        return reply

    def _runner(self, action: str, session: Path, *extra: str) -> list[str]:
        return [sys.executable, "-B", str(RUNNER), action, "--session", str(session), *extra]

    def _fleet(self, action: str, session: Path, *extra: str) -> list[str]:
        return [sys.executable, "-B", str(FLEET), action, "--session", str(session),
                "--env-file", self.config["aws"]["env_file"], *extra]

    def run_task(self, app: str) -> dict:
        directory = self.output / app
        directory.mkdir(mode=0o700)
        session = directory / "session"
        state = {"app": app, "directory": str(directory), "session": str(session),
                 "status": "starting", "steps": [], "accepted": False,
                 "judge_ok": False, "started_at": utc()}
        save(directory / "status.json", state)
        if self.cancelled.is_set():
            state.update(status="needs_attention", cancelled=True, resource_created=False,
                         failure_stage="cancelled", failure_reasons=["cancelled before task started"],
                         finished_at=utc())
            self._record_score(state)
            return state
        env = ["--env-file", self.config["aws"]["env_file"],
               "--provider-python", sys.executable]
        agent = self.config["agent"]
        selected_backend = normalize_backend(agent.get("backend", "codex"))
        agent_choice = ["--agent", selected_backend]
        provider = ["--provider-config", agent["provider_config"],
                    "--api-key-file", agent["api_key_file"]]
        stage_ok = False
        model_attempted = False
        model_ok = False
        exit_ok = False
        collection_ok = False
        guest_check_ok = False
        try:
            stages = [
                ("stage", self._runner("stage", session, "--app", app, *env), 18000),
                ("smoke", self._runner("smoke", session, *env), 1800),
                ("install-agent", self._runner("install-agent", session, *env, *agent_choice), 2400),
                ("prepare", self._runner("prepare", session, "--app", app, *env, *agent_choice,
                                         "--model-name", agent["model"],
                                         "--reasoning-effort", agent.get("reasoning_effort", "")), 120),
                ("seal-network", self._runner("seal-network", session, *env, *provider), 900),
                ("verify-network", self._runner("verify-network", session, *env, *provider), 900),
            ]
            for name, argv, timeout in stages:
                if not self._call(state, name, argv, timeout):
                    raise RuntimeError(f"{name} failed")
                if name == "stage":
                    stage_ok = True
            model_attempted = True
            model_ok = self._call(state, "model-run", self._runner("run", session, *env,
                                   "--mode", "model", *provider), MODEL_STAGE_TIMEOUT_SECONDS)
        except RuntimeError:
            pass
        finally:
            try:
                if model_attempted:
                    if self._call(state, "exit-confirm", self._fleet("exit-confirm", session), 120, finalizer=True):
                        try:
                            exit_ok = self._reply(directory, "exit-confirm").get("agent_exit_confirmed") is True
                        except (OSError, ValueError, json.JSONDecodeError):
                            exit_ok = False
                    if not exit_ok:
                        state["steps"][-1]["ok"] = False
                        state["steps"][-1]["reason"] = "guest exit not confirmed"
                    state["agent_exit_confirmed"] = exit_ok
                    save(directory / "status.json", state)
                    if exit_ok:
                        if self._call(state, "guest-artifact-check", self._fleet("exec", session,
                                      "--user", "qa", "--timeout", "60", "--command",
                                      "python3 /opt/swe-gui/task/validate_report.py "
                                      "--report /home/qa/output/qa_report.html "
                                      "--coverage /home/qa/output/coverage.html "
                                      "--template /opt/swe-gui/task/report_template.html "
                                      "--prefer-submitted"), 120, finalizer=True):
                            try:
                                reply = self._reply(directory, "guest-artifact-check")
                                if not isinstance(reply.get("stdout"), str):
                                    raise ValueError("guest artifact check stdout must be text")
                                artifact_check = json.loads(reply["stdout"])
                                if not isinstance(artifact_check, dict):
                                    raise ValueError("guest artifact check must return a JSON object")
                                guest_check_ok = (type(reply.get("return_code")) is int
                                    and reply["return_code"] == 0 and artifact_check.get("valid") is True)
                            except (OSError, ValueError, json.JSONDecodeError):
                                guest_check_ok = False
                        if not guest_check_ok:
                            state["steps"][-1]["ok"] = False
                            state["steps"][-1]["reason"] = "guest artifact test failed"
                        state["guest_artifact_check_ok"] = guest_check_ok
                        save(directory / "status.json", state)
                        self._call(state, "collect-trajectories", self._fleet("download-dir", session,
                                   "--source", "/home/qa/output/agent_runs", "--target",
                                   str(session / "recovered-agent-runs")), 1800, finalizer=True)
                        collection_ok = self._call(state, "collect", self._fleet("collect", session), 600, finalizer=True)
            except Exception as error:
                state["steps"].append({"name": state["status"], "ok": False,
                    "error_type": type(error).__name__, "reason": "artifact recovery raised an exception"})
            finally:
                if model_attempted and (session / "identity.json").is_file() and (session / "fleet.json").is_file():
                    try:
                        acceptance = assess(session, ROOT / "tasks" / app, model=agent["model"],
                                            reasoning_effort=agent.get("reasoning_effort", ""), backend=selected_backend,
                                            model_command_ok=model_ok, exit_confirmed=exit_ok,
                                            collection_command_ok=collection_ok,
                                            guest_artifact_check_ok=guest_check_ok)
                    except (OSError, ValueError, KeyError, TypeError, json.JSONDecodeError) as error:
                        acceptance = {"accepted": False, "reasons": [f"acceptance check failed: {type(error).__name__}"]}
                    save(directory / "acceptance.json", acceptance)
                    state["accepted"] = acceptance["accepted"]
                    state["failure_reasons"] = acceptance.get("reasons", [])
                    save(directory / "status.json", state)
                # Preserve an unverified guest for finite host-side evidence review.
                binding_exists = (session / "fleet.json").is_file()
                stop_name = "stop"
                if model_attempted and (not state["accepted"] or
                                        not all(step.get("ok") for step in state["steps"])):
                    stopped = False
                    state.setdefault("failure_reasons", []).append(
                        "guest evidence or collection is incomplete; resource closure requires finite host-side review")
                elif binding_exists:
                    stopped = self._call(state, "stop", self._fleet("stop", session), 900, finalizer=True)
                    if not stopped:
                        stop_name = "stop-failed-stage"
                        stopped = self._call(state, "stop-failed-stage",
                                             self._fleet("stop-failed-stage", session), 900, finalizer=True)
                elif (session / "identity.json").is_file():
                    stop_name = "stop-failed-stage"
                    stopped = self._call(state, "stop-failed-stage",
                                         self._fleet("stop-failed-stage", session), 900, finalizer=True)
                else:
                    stopped = False
                    state["resource_created"] = False
                state["instance_stopped"] = False
                state["closure_review_required"] = True
                if stopped:
                    try:
                        method = verified_stop_receipt(session, stop_name)
                    except (OSError, ValueError, KeyError, TypeError, json.JSONDecodeError) as error:
                        state.setdefault("failure_reasons", []).append(f"stop receipt check failed: {type(error).__name__}")
                    else:
                        state["instance_stopped"] = True
                        state["stop_method"] = method
                        state["closure_review_required"] = method != "guest_shutdown"
                        if state["closure_review_required"]:
                            state.setdefault("failure_reasons", []).append(
                                f"{method} requires finite host-side closure review")
                # Judge reads verified local artifacts; a VM closure failure
                # does not invalidate them. Keep all model and recovery gates.
                if (state["accepted"] and exit_ok and guest_check_ok and collection_ok
                        and all(step.get("ok") for step in state["steps"]
                                if step["name"] not in RESOURCE_FINALIZER_STEPS)
                        and not self.cancelled.is_set()):
                    judge = self.config["judge"]
                    argv = self._runner("judge", session, "--output-dir", str(directory / "evaluation"),
                                        "--", sys.executable, str(JUDGE_CLIENT),
                                        "--provider-config", judge["provider_config"],
                                        "--api-key-file", judge["api_key_file"],
                                        "--model", judge["model"],
                                        "--reasoning-effort", judge["reasoning_effort"],
                                        "--timeout-seconds", str(judge["timeout_seconds"]),
                                        "--max-attempts", str(judge["max_attempts"]),
                                        "--prompt", "{prompt}", "--answer", "{answer}")
                    state["judge_ok"] = self._call(state, "judge", argv,
                                                    judge["timeout_seconds"] * judge["max_attempts"] + 300,
                                                    finalizer=False)
                    if state["judge_ok"]:
                        try:
                            score = json.loads((directory / "evaluation/score.json").read_text(encoding="utf-8"))
                            if (not isinstance(score, dict) or type(score.get("hits")) is not int or type(score.get("total")) is not int
                                    or score["total"] != self.reference_totals[app]
                                    or not 0 <= score["hits"] <= score["total"]
                                    or type(score.get("score")) is not int or score["score"] != score["hits"]
                                    or score.get("coverage") != score["hits"] / score["total"]):
                                raise ValueError("invalid Judge score")
                            if "reference_results" in score:
                                reference, _ = task_reference(ROOT / "tasks" / app)
                                expected = parse_answer(json.dumps({
                                    "matched_count": score["hits"],
                                    "total_reference_count": score["total"],
                                    "reference_results": score["reference_results"],
                                }), BUG_HEADING.findall(reference))
                                if score != expected:
                                    raise ValueError("invalid Judge reference results")
                            state["score"] = score
                            state["judge_score"] = score.copy()
                            save(directory / "evaluation/judge-score.json", state["judge_score"])
                        except (OSError, ValueError, KeyError, TypeError, json.JSONDecodeError):
                            state["judge_ok"] = False
                            state["score_error"] = "Judge command returned no valid score"
                            state["steps"][-1]["ok"] = False
                            state.setdefault("failure_reasons", []).append(state["score_error"])
                state["finished_at"] = utc()
                state["cancelled"] = self.cancelled.is_set()
                state["status"] = "completed" if (stage_ok and model_ok and state["accepted"]
                    and state.get("instance_stopped") and state["judge_ok"]
                    and not state["closure_review_required"]
                    and all(step.get("ok") for step in state["steps"])
                    and not self.cancelled.is_set()) else "needs_attention"
                self._record_score(state)
        return state

    def run(self) -> dict:
        summary = self._start_summary()
        with ThreadPoolExecutor(max_workers=self.config["execution"]["max_parallel"]) as pool:
            futures = {pool.submit(self.run_task, app): app for app in self.config["tasks"]}
            for future in as_completed(futures):
                app = futures[future]
                try:
                    task = future.result()
                except Exception as error:
                    directory = self.output / app
                    directory.mkdir(mode=0o700, exist_ok=True)
                    try:
                        task = json.loads((directory / "status.json").read_text(encoding="utf-8"))
                    except (OSError, ValueError):
                        task = {"app": app, "directory": str(directory), "steps": [],
                                "accepted": False, "judge_ok": False}
                    task.update(status="needs_attention", error_type=type(error).__name__,
                                failure_stage=task.get("status", "controller"), finished_at=utc())
                    task.setdefault("failure_reasons", []).append(f"controller exception: {type(error).__name__}")
                    self._record_score(task)
                summary["tasks"][app] = self._task_summary(task)
                self._aggregate(summary)
        summary["finished_at"] = utc()
        summary["status"] = ("completed" if not self.cancelled.is_set() and
                             all(item["status"] == "completed" for item in summary["tasks"].values())
                             else "needs_attention")
        self._aggregate(summary)
        return summary
