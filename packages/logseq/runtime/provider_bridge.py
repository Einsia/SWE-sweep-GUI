#!/usr/bin/env python3
"""Keep the sealed model relay alive for one Harbor trial via system Python."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import re
import shlex
import signal
import subprocess
import sys
import time

from botocore import exceptions as aws_errors

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from runtime import fleet
from runtime.backends import normalize_backend
from runtime.environment import network
from runtime.timing import BINDING_CACHE_SECONDS


class PendingBinding:
    """Reuse only the scan binding; every approval still revalidates ownership."""

    def __init__(self):
        self.record = None
        self.checked_at = 0.0
        self.session = None

    def get(self, ec2, session: Path) -> dict:
        now = time.monotonic()
        if self.record is None or self.session != session or now - self.checked_at >= BINDING_CACHE_SECONDS:
            record, _ = fleet.load_binding(session, ec2, running=True)
            self.record, self.checked_at = record, now
            self.session = session
        return self.record


def transient_transport_error(exc: Exception) -> bool:
    """Retry communication failures only; identity/isolation findings are final."""
    if isinstance(exc, (aws_errors.EndpointConnectionError, aws_errors.ConnectionClosedError,
                        aws_errors.ReadTimeoutError, aws_errors.ConnectTimeoutError)):
        return True
    if isinstance(exc, aws_errors.ClientError):
        return exc.response.get("Error", {}).get("Code") in {
            "RequestLimitExceeded", "Throttling", "ThrottlingException", "ServiceUnavailable",
            "InternalError", "InternalFailure", "RequestTimeout",
        }
    if isinstance(exc, subprocess.TimeoutExpired):
        command = exc.cmd
        return bool(command) and isinstance(command, (list, tuple)) and Path(command[0]).name in {"ssh", "scp"}
    if not isinstance(exc, RuntimeError):
        return False
    text = str(exc)
    if not text.startswith(("Guest transport or identity check failed (255):", "SCP failed (255):")):
        return False
    if any(message in text.lower() for message in ("permission denied", "host key", "authentication failed")):
        return False
    return any(message in text.lower() for message in (
        "connection reset", "connection timed out", "connection refused", "broken pipe",
        "connection closed by", "no route to host", "network is unreachable",
    ))


def pending_gates(ec2, session: Path, binding: PendingBinding | None = None) -> list[dict]:
    record = (binding or PendingBinding()).get(ec2, session)
    script = """import glob, json, os
pending = []
for path in glob.glob('/home/qa/output/agent_runs/attempt-*/gates/request-*.json'):
    if os.path.islink(path):
        continue
    try:
        with open(path, encoding='utf-8') as source:
            item = json.load(source)
    except (OSError, ValueError):
        continue
    turn = item.get('turn') if isinstance(item, dict) else None
    if not isinstance(turn, int):
        pending.append(item)
        continue
    target = '/opt/swe-gui/network/gates/{}/{:03d}.json'.format(item.get('attempt'), turn)
    if not os.path.isfile(target):
        pending.append(item)
print(json.dumps(pending))
"""
    done = fleet.remote_exec(record, session, shlex.join(["python3", "-c", script]), timeout=30)
    requests = json.loads(done.stdout.decode("utf-8"))
    if not isinstance(requests, list):
        raise ValueError("guest gate scan returned invalid data")
    for item in requests:
        if (not isinstance(item, dict)
                or not isinstance(item.get("attempt"), str)
                or not re.fullmatch(r"attempt-[0-9a-f]{32}", item["attempt"])
                or not isinstance(item.get("turn"), int) or not 1 <= item["turn"] <= 1000000
                or not isinstance(item.get("token"), str)
                or not re.fullmatch(r"[0-9a-f]{32}", item["token"])):
            raise ValueError("guest gate request is malformed")
    return requests


def approve_gate(ec2, session: Path, item: dict) -> dict:
    record, _ = fleet.load_binding(session, ec2, running=True)
    script = """import json, os, pathlib, stat, sys
base = pathlib.Path('/opt/swe-gui/network/gates')
for directory in (base.parent, base, base / sys.argv[1]):
    directory.mkdir(mode=0o755, exist_ok=True)
    info = directory.lstat()
    assert stat.S_ISDIR(info.st_mode) and info.st_uid == 0
    assert stat.S_IMODE(info.st_mode) & 0o022 == 0
path = base / sys.argv[1] / ('{:03d}.json'.format(int(sys.argv[2])))
expected = {'attempt': sys.argv[1], 'turn': int(sys.argv[2]), 'token': sys.argv[3]}
if path.exists() or path.is_symlink():
    info = path.lstat()
    assert stat.S_ISREG(info.st_mode) and info.st_uid == 0 and stat.S_IMODE(info.st_mode) & 0o022 == 0
    with path.open(encoding='utf-8') as source:
        assert json.load(source) == expected, 'existing gate approval differs'
    sys.exit(0)
fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o644)
with os.fdopen(fd, 'w', encoding='utf-8') as output:
    json.dump(expected, output)
    output.write('\\n')
"""
    argv = ["python3", "-c", script, item["attempt"], str(item["turn"]), item["token"]]
    fleet.remote_exec(record, session, shlex.join(argv), timeout=30)
    return {"approved": item["attempt"], "turn": item["turn"]}


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--session", type=Path, required=True)
    parser.add_argument("--provider-config", type=Path, required=True)
    parser.add_argument("--api-key-file", type=Path, required=True)
    # SWE_SWEEP_GUI_AGENT_BACKENDS_BRIDGE
    parser.add_argument("--agent", type=normalize_backend, choices=("codex", "claude-code"), default="codex")
    parser.add_argument("--model-name", required=True)
    parser.add_argument("--reasoning-effort", required=True)
    parser.add_argument("--env-file", type=Path)
    args = parser.parse_args()
    fleet.load_env(args.env_file)
    ec2 = fleet.ec2_client()
    binding = PendingBinding()

    def interrupted(signum, _frame):
        raise SystemExit(128 + signum)

    for sig in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
        signal.signal(sig, interrupted)
    with network.relay_tunnel(
        ec2, args.session, provider_config=args.provider_config,
        api_key_file=args.api_key_file, model_name=args.model_name,
        reasoning_effort=args.reasoning_effort, agent=args.agent,
    ) as relay:
        print(json.dumps({"ready": True}), flush=True)
        for line in sys.stdin:
            try:
                request = json.loads(line)
                action = request["action"]
                if action != "quit":
                    network.check_relay_health(relay)
                if action == "verify":
                    result = fleet.verify_network(
                        ec2, args.session,
                        minimum_remaining_seconds=request.get("minimum_remaining_seconds", 0))
                elif action == "seal":
                    result = fleet.seal_network(
                        ec2, args.session, service_seconds=request.get("service_seconds"))
                elif action == "pending":
                    result = pending_gates(ec2, args.session, binding)
                elif action == "approve":
                    result = approve_gate(ec2, args.session, request["item"])
                elif action == "quit":
                    print(json.dumps({"ok": True}), flush=True)
                    break
                else:
                    raise ValueError(f"unsupported bridge action: {action}")
                print(json.dumps({"ok": True, "result": result}), flush=True)
            except Exception as exc:
                print(json.dumps({"ok": False, "error": f"{type(exc).__name__}: {exc}",
                                  "retryable": transient_transport_error(exc)}), flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
