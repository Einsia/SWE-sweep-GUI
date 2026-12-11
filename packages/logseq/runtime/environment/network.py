"""Session-scoped model relay and live guest egress gate."""
from __future__ import annotations

from contextlib import contextmanager
from datetime import datetime, timezone
import hashlib
import json
import math
import os
from pathlib import Path
import re
import secrets
import shlex
import socket
import subprocess
import sys
import time

try:
    from .. import fleet
    from ..backends import normalize_backend, load_provider, backend_spec
    from ..timing import AGENT_TIMEOUT_SECONDS
except ImportError:
    import fleet
    from backends import normalize_backend, load_provider, backend_spec
    from timing import AGENT_TIMEOUT_SECONDS


HERE = Path(__file__).resolve().parent
GUEST = "/opt/swe-gui/network"
QA_CHECKS = "/home/qa/network-checks"
RELAY_HOST = "swe-sweep-gui-model-relay.test"
RELAY_PORT = 18443

# Service lifetime is distinct from the bounded setup window.
LOGSEQ_PRETRIAL_SECONDS = 1800
LOGSEQ_COLLECTION_SECONDS = 600
LOGSEQ_DEFAULT_VERIFIER_SECONDS = 1200


def logseq_service_budget(agent_seconds=AGENT_TIMEOUT_SECONDS,
                          verifier_seconds=LOGSEQ_DEFAULT_VERIFIER_SECONDS) -> dict:
    """Budget one finite trial plus explicit startup and collection reserves."""
    values = []
    for name, value in (("agent", agent_seconds), ("verifier", verifier_seconds)):
        if (isinstance(value, bool) or not isinstance(value, (int, float))
                or not math.isfinite(value) or value <= 0):
            raise ValueError(f"Logseq {name} timeout must be finite and positive")
        values.append(math.ceil(value))
    agent, verifier = values
    minimum = agent + verifier + LOGSEQ_COLLECTION_SECONDS
    return {"agent_seconds": agent, "verifier_seconds": verifier,
            "pretrial_seconds": LOGSEQ_PRETRIAL_SECONDS,
            "collection_seconds": LOGSEQ_COLLECTION_SECONDS,
            "service_seconds": minimum + LOGSEQ_PRETRIAL_SECONDS,
            "minimum_remaining_seconds": minimum}


def _service_seconds(value: int | None) -> int:
    if value is None:
        return logseq_service_budget()["service_seconds"]
    if type(value) is not int or value <= 0:
        raise ValueError("Logseq service_seconds must be a positive integer")
    return value


def _minimum_remaining_seconds(value: int) -> int:
    if type(value) is not int or value < 0:
        raise ValueError("minimum_remaining_seconds must be a nonnegative integer")
    return value


def _check_service_remaining(verified: dict, minimum: int) -> None:
    if minimum:
        remaining = verified.get("service_remaining_seconds")
        if (isinstance(remaining, bool) or not isinstance(remaining, (int, float))
                or not math.isfinite(remaining) or remaining < minimum):
            raise ValueError("Logseq service budget cannot cover this trial; "
                             "a new controlled epoch is required")


def check_relay_health(relay: dict) -> None:
    """Detect a dead tunnel locally before permitting another guest turn."""
    for name in ("relay_process", "tunnel_process"):
        process = relay[name]
        if process.poll() is not None:
            raise RuntimeError(f"{name} exited; stopping this trial without replaying model requests")


def _owned(ec2, session: Path) -> dict:
    record, _ = fleet.load_binding(session, ec2, running=True)
    if record.get("session_dir") != str(session) or (session / "cleanup.json").exists():
        raise ValueError("Network operation requires the live, unfinished owned session")
    return record


def _private(session: Path) -> Path:
    path = session / "private-network"
    if path.is_symlink():
        raise ValueError("Private network directory must not be a symlink")
    path.mkdir(mode=0o700, exist_ok=True)
    path.chmod(0o700)
    return path


def _write_secret(path: Path, value: str) -> None:
    if path.exists() or path.is_symlink():
        raise FileExistsError(path)
    with path.open("x") as output:
        output.write(value)
    path.chmod(0o600)


def _openssl(*args: str) -> None:
    subprocess.run(["openssl", *args], check=True, capture_output=True, timeout=30)


def _create_tls(private: Path) -> None:
    ca = private / "relay-ca.pem"
    if ca.exists():
        valid = subprocess.run(["openssl", "x509", "-checkend", "50000", "-noout",
                                "-in", str(private / "relay-cert.pem")],
                               capture_output=True, timeout=10, check=False)
        if valid.returncode == 0:
            return
        for name in ("relay-ca.pem", "relay-ca-key.pem", "relay-key.pem", "relay.csr",
                     "relay-cert.pem", "relay-ca.srl", "leaf-extensions"):
            (private / name).unlink(missing_ok=True)
    _openssl("req", "-x509", "-newkey", "rsa:2048", "-nodes", "-days", "2",
             "-subj", "/CN=SWESweepGUI Session Relay CA",
             "-addext", "basicConstraints=critical,CA:TRUE",
             "-addext", "keyUsage=critical,keyCertSign,cRLSign",
             "-keyout", str(private / "relay-ca-key.pem"), "-out", str(ca))
    _openssl("req", "-new", "-newkey", "rsa:2048", "-nodes",
             "-subj", f"/CN={RELAY_HOST}", "-keyout", str(private / "relay-key.pem"),
             "-out", str(private / "relay.csr"))
    _write_secret(private / "leaf-extensions",
                  "basicConstraints=critical,CA:FALSE\n"
                  "keyUsage=critical,digitalSignature,keyEncipherment\n"
                  "extendedKeyUsage=serverAuth\n"
                  f"subjectAltName=DNS:{RELAY_HOST}\n")
    _openssl("x509", "-req", "-in", str(private / "relay.csr"),
             "-CA", str(ca), "-CAkey", str(private / "relay-ca-key.pem"),
             "-CAcreateserial", "-days", "2", "-extfile", str(private / "leaf-extensions"),
             "-out", str(private / "relay-cert.pem"))
    for path in private.iterdir():
        if path.is_file():
            path.chmod(0o600)


def _free_port() -> int:
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        return sock.getsockname()[1]


def _wait_local(port: int, process: subprocess.Popen) -> None:
    for _ in range(60):
        if process.poll() is not None:
            raise RuntimeError("Model relay exited during startup")
        try:
            with socket.create_connection(("127.0.0.1", port), timeout=0.2):
                return
        except OSError:
            time.sleep(0.1)
    raise RuntimeError("Model relay did not listen on its local port")


def _guest_config(model_name: str, reasoning_effort: str, token: str) -> tuple[str, str]:
    if not model_name or any(c in model_name for c in "\r\n"):
        raise ValueError("Explicit model name is required")
    if reasoning_effort not in {"low", "medium", "high", "xhigh", "max", "ultra"}:
        raise ValueError("Unsupported reasoning effort")
    config = (f"model = {json.dumps(model_name)}\n"
              f"model_reasoning_effort = {json.dumps(reasoning_effort)}\n"
              "model_provider = \"swe_sweep_gui_relay\"\n"
              "model_instructions_file = \"/opt/swe-gui/task/system.md\"\n"
              "approval_policy = \"never\"\n"
              "sandbox_mode = \"danger-full-access\"\n"
              "web_search = \"disabled\"\n"
              "project_doc_max_bytes = 0\n"
              "project_root_markers = []\n\n"
              "[model_providers.swe_sweep_gui_relay]\n"
              "name = \"SWESweepGUI fixed model relay\"\n"
              f"base_url = \"https://{RELAY_HOST}:{RELAY_PORT}/v1\"\n"
              "wire_api = \"responses\"\n"
              "requires_openai_auth = true\n"
              "supports_websockets = false\n")
    auth = json.dumps({"auth_mode": "apikey", "OPENAI_API_KEY": token}) + "\n"
    return config, auth


# SWE_SWEEP_GUI_AGENT_BACKENDS_NETWORK
def _claude_guest_config(model_name: str, token: str, provider_options: dict | None = None) -> str:
    if not model_name or any(c in model_name for c in "\r\n"):
        raise ValueError("Explicit model name is required")
    env = {
        "ANTHROPIC_BASE_URL": f"https://{RELAY_HOST}:{RELAY_PORT}",
        "ANTHROPIC_AUTH_TOKEN": token,
        "ANTHROPIC_MODEL": model_name,
        "ANTHROPIC_DEFAULT_HAIKU_MODEL": model_name,
        "ANTHROPIC_DEFAULT_SONNET_MODEL": model_name,
        "ANTHROPIC_DEFAULT_OPUS_MODEL": model_name,
        "ANTHROPIC_SMALL_FAST_MODEL": model_name,
        "NODE_EXTRA_CA_CERTS": GUEST + "/relay-ca.pem",
        "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC": "1",
        "CLAUDE_CODE_DISABLE_BACKGROUND_TASKS": "1",
        "CLAUDE_CODE_DISABLE_OFFICIAL_MARKETPLACE_AUTOINSTALL": "1",
        "DISABLE_AUTOUPDATER": "1",
        "DISABLE_TELEMETRY": "1",
        "DISABLE_ERROR_REPORTING": "1",
    }
    if (provider_options or {}).get("disable_thinking", False):
        env.update({"MAX_THINKING_TOKENS": "0", "CLAUDE_CODE_EFFORT_LEVEL": "unset"})
    return json.dumps({"env": env}, indent=2) + "\n"


def _install_guest_relay(record: dict, session: Path, private: Path, model_name: str,
                         reasoning_effort: str, token: str, agent: str = "codex",
                         provider_options: dict | None = None) -> None:
    agent = normalize_backend(agent)
    fleet.upload_file(record, session, private / "relay-ca.pem", GUEST + "/relay-ca.pem")
    if agent == "claude-code":
        config_path = private / "guest-settings.json"
        config_path.write_text(_claude_guest_config(model_name, token, provider_options))
        config_path.chmod(0o600)
        try:
            fleet.upload_file(record, session, config_path,
                              backend_spec(agent)["home"] + "/settings.json", secret=True)
        finally:
            config_path.unlink(missing_ok=True)
    else:
        config, auth = _guest_config(model_name, reasoning_effort, token)
        config_path = private / "guest-config.toml"
        auth_path = private / "guest-auth.json"
        config_path.write_text(config)
        auth_path.write_text(auth)
        config_path.chmod(0o600)
        auth_path.chmod(0o600)
        try:
            fleet.upload_file(record, session, config_path, "/home/qa/.codex-swe-sweep-gui/config.toml")
            fleet.upload_file(record, session, auth_path, "/home/qa/.codex-swe-sweep-gui/auth.json", secret=True)
        finally:
            auth_path.unlink(missing_ok=True)
    hosts_line = f"127.0.0.1 {RELAY_HOST}"
    command = ("python3 -c " + shlex.quote(
        "from pathlib import Path; p=Path('/etc/hosts'); s=p.read_text(); "
        f"line={hosts_line!r}; host={RELAY_HOST!r}; "
        "matches=[x for x in s.splitlines() if host in x.split()]; "
        "assert not matches or matches == [line], 'conflicting relay host mapping'; "
        "p.write_text(s + ('' if s.endswith('\\n') else '\\n') + line + '\\n') if not matches else None")
    )
    fleet.remote_exec(record, session, command)


@contextmanager
def relay_tunnel(ec2, session: Path, *, provider_config: Path, api_key_file: Path,
                 model_name: str, reasoning_effort: str, agent: str = "codex"):
    """Keep the selected fixed model relay and guest loopback tunnel alive."""
    agent = normalize_backend(agent)
    provider_options = load_provider(provider_config, agent)
    if provider_options.get("disable_thinking") and reasoning_effort:
        raise ValueError("disable_thinking cannot be combined with reasoning_effort")
    session = fleet.session_path(session)
    record = _owned(ec2, session)
    _restore_admin_password(session, record)
    for path in (provider_config, api_key_file):
        if not path.is_file() or path.is_symlink():
            raise FileNotFoundError(path)
    private = _private(session)
    _create_tls(private)
    token = secrets.token_urlsafe(32)
    token_file = private / "trial-token"
    token_file.write_text(token + "\n")
    token_file.chmod(0o600)
    port = _free_port()
    relay_log = (private / "relay.stderr.log").open("ab")
    tunnel_log = (private / "tunnel.stderr.log").open("ab")
    relay = tunnel = None
    try:
        relay = subprocess.Popen([
            sys.executable, str(HERE / ("anthropic_relay.py" if agent == "claude-code" else "responses_relay.py")),
            "--config", str(provider_config), "--key-file", str(api_key_file),
            "--token-file", str(token_file), "--listen-port", str(port),
            "--server-cert", str(private / "relay-cert.pem"),
            "--server-key", str(private / "relay-key.pem"),
            "--audit-file", str(private / "relay-audit.jsonl")],
            stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=relay_log)
        _wait_local(port, relay)
        tunnel = subprocess.Popen([
            "ssh", *fleet.ssh_options(session), "-N", "-o", "ExitOnForwardFailure=yes",
            "-o", "ServerAliveInterval=10", "-o", "ServerAliveCountMax=3",
            "-R", f"127.0.0.1:{RELAY_PORT}:127.0.0.1:{port}",
            record.get("ssh_user", "user") + "@" + fleet.ssh_address(record)],
            stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=tunnel_log)
        for _ in range(30):
            if tunnel.poll() is not None:
                raise RuntimeError("Reverse SSH model tunnel exited during startup")
            result = fleet.remote_exec(record, session,
                                       f"ss -H -lnt 'sport = :{RELAY_PORT}' | grep -F 127.0.0.1",
                                       check=False, timeout=30)
            if result.returncode == 0:
                break
            time.sleep(0.3)
        else:
            raise RuntimeError("Guest relay port did not bind on loopback")
        _install_guest_relay(record, session, private, model_name, reasoning_effort, token, agent, provider_options)
        yield {"session": str(session), "relay_host": RELAY_HOST, "agent": agent,
               "guest_port": RELAY_PORT, "guest_ca": GUEST + "/relay-ca.pem",
               "relay_process": relay, "tunnel_process": tunnel}
    finally:
        for process in (tunnel, relay):
            if process is not None and process.poll() is None:
                process.terminate()
                try:
                    process.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    process.kill()
                    process.wait()
        token_file.unlink(missing_ok=True)
        relay_log.close()
        tunnel_log.close()


def _guest_status(record: dict, session: Path) -> tuple[str, str]:
    boot = fleet.remote_exec(record, session, "cat /proc/sys/kernel/random/boot_id").stdout.decode().strip()
    raw = fleet.remote_exec(record, session,
                            "nft -j list table inet swe_sweep_gui_guest_egress").stdout.decode()
    parsed = json.loads(raw)
    entries = [entry for entry in parsed.get("nftables", []) if "metainfo" not in entry]
    if not entries or "table" not in entries[0]:
        raise ValueError("Guest nft table is missing or malformed")
    digest = hashlib.sha256(json.dumps(entries, sort_keys=True, separators=(",", ":")).encode()).hexdigest()
    return boot, digest


def _probe(record: dict, session: Path, phase: str, baseline: str | None = None) -> dict:
    command = f"python3 {GUEST}/guest_checks.py --phase {phase} --output-dir {QA_CHECKS}"
    if baseline:
        command += " --baseline " + shlex.quote(baseline)
    output = fleet.remote_exec(record, session, command, user="qa", timeout=120)
    guest_path = output.stdout.decode().strip().splitlines()[-1]
    local = session / f"network-{phase}-{int(time.time() * 1000)}.json"
    fleet.download_file(record, session, guest_path, local)
    return {"guest_path": guest_path, "local_path": str(local), "report": json.loads(local.read_text())}


def _check_probe(report: dict, baseline: dict) -> None:
    checks = report["checks"]
    for key in ("github_direct_ipv4_443", "public_example_direct_ipv4_443", "github_ssh_ipv4_22"):
        if baseline["checks"].get(key, {}).get("status") != "passed":
            raise ValueError(f"Pre-seal baseline did not establish reachable {key}")
        if checks.get(key, {}).get("status") != "blocked":
            raise ValueError(f"Guest egress was not blocked: {key}")
    for key in ("identity", "sudo_noninteractive_denied", "gui_x11_screenshot"):
        if checks.get(key, {}).get("status") != "passed":
            raise ValueError(f"Guest security or GUI check failed: {key}")
    for key, value in checks.items():
        if key.startswith(("github", "git_https", "public_example", "imds_")):
            if value.get("status") not in ("blocked", "not_applicable"):
                raise ValueError(f"Guest internet access or probe error: {key}")


def _relay_probe(record: dict, session: Path) -> None:
    command = ("curl -q --silent --show-error --noproxy '*' --max-time 8 "
               f"--cacert {GUEST}/relay-ca.pem -o /dev/null -w '%{{http_code}}' "
               f"https://{RELAY_HOST}:{RELAY_PORT}/v1/responses")
    done = fleet.remote_exec(record, session, command, user="qa", timeout=20)
    if done.stdout.decode().strip() != "405":
        raise ValueError("Guest TLS relay is unavailable or did not enforce its path")


def _restore_admin_password(session: Path, record: dict) -> None:
    if record.get("bootstrap_mode") == "direct_ssh":
        return
    private = _private(session)
    path = private / "admin-password"
    pending = private / "admin-password.pending"
    if path.is_symlink() or pending.is_symlink():
        raise ValueError("Admin password files must not be symlinks")
    if path.is_file():
        os.environ["SWE_GUI_CLIENT_PASSWORD"] = path.read_text().strip()
    elif pending.is_file():
        previous = os.environ.get("SWE_GUI_CLIENT_PASSWORD")
        os.environ["SWE_GUI_CLIENT_PASSWORD"] = pending.read_text().strip()
        try:
            fleet.remote_exec(record, session, "true")
        except (RuntimeError, ValueError):
            if previous is None:
                os.environ.pop("SWE_GUI_CLIENT_PASSWORD", None)
                raise RuntimeError("Pending administrator password is unverified; supply the original password")
            else:
                os.environ["SWE_GUI_CLIENT_PASSWORD"] = previous
                fleet.remote_exec(record, session, "true")
                pending.unlink()
                (private / "new-admin-password").unlink(missing_ok=True)
        else:
            pending.rename(path)
            (private / "new-admin-password").unlink(missing_ok=True)


def _wait_for_ssh_reload(record: dict, session: Path) -> None:
    """Require a fresh privileged connection after sshd reopens its listener."""
    for attempt in range(10):
        try:
            fleet.remote_exec(record, session, "id -u && test \"$(id -un)\" = root", timeout=20)
            return
        except RuntimeError as exc:
            if "Connection refused" not in str(exc) or attempt == 9:
                raise
            time.sleep(0.5)


def seal_network(ec2, session: Path, *, service_seconds: int | None = None) -> dict:
    """Seal only after app, GUI and agent are installed; commit after live checks."""
    service_seconds = _service_seconds(service_seconds)
    session = fleet.session_path(session)
    record = _owned(ec2, session)
    _restore_admin_password(session, record)
    for name in ("readiness.json", "smoke.json", "agent-install.json"):
        receipt = json.loads((session / name).read_text())
        if receipt.get("instance_id") != record["instance_id"]:
            raise ValueError(f"Missing or mismatched pre-seal receipt: {name}")
    if (session / "network-seal.json").exists():
        raise ValueError("Session already sealed; use verify_network")
    fleet.upload_dir(record, session, HERE, GUEST)
    fleet.remote_exec(record, session, f"install -d -o qa -g qa -m 0700 {QA_CHECKS}")
    fleet.remote_exec(record, session, "bash " + GUEST + "/guest_hardening.sh")
    baseline = _probe(record, session, "baseline")
    for key in ("github_direct_ipv4_443", "public_example_direct_ipv4_443", "github_ssh_ipv4_22"):
        if baseline["report"]["checks"].get(key, {}).get("status") != "passed":
            raise ValueError(f"Internet baseline did not pass: {key}")
    private = _private(session)
    if record.get("bootstrap_mode") != "direct_ssh" and not (private / "admin-password").exists():
        password = secrets.token_urlsafe(40)
        temporary = private / "new-admin-password"
        _write_secret(temporary, record.get("ssh_user", "user") + ":" + password + "\n")
        pending = private / "admin-password.pending"
        _write_secret(pending, password + "\n")
        guest_temp = fleet.upload_to_user(record, session, temporary)
        fleet.remote_exec(record, session,
                          "chpasswd < " + shlex.quote(guest_temp) + " && rm -f -- " + shlex.quote(guest_temp))
        pending.rename(private / "admin-password")
        temporary.unlink()
        os.environ["SWE_GUI_CLIENT_PASSWORD"] = password
    fleet.remote_exec(record, session,
                      "printf 'PasswordAuthentication no\\nKbdInteractiveAuthentication no\\nPermitRootLogin no\\n' "
                      "> /etc/ssh/sshd_config.d/00-swe-sweep-gui.conf && /usr/sbin/sshd -t && systemctl reload ssh")
    _wait_for_ssh_reload(record, session)
    script = GUEST + "/guest_isolation.py"
    applied = False
    logseq_epoch = None
    try:
        fleet.remote_exec(record, session, f"python3 {script} apply")
        applied = True
        fleet.remote_exec(record, session, f"python3 {script} status | grep -F 'rollback_timer_active=True'")
        _relay_probe(record, session)
        sealed = _probe(record, session, "sealed", baseline["guest_path"])
        _check_probe(sealed["report"], baseline["report"])
        boot, digest = _guest_status(record, session)
        if record["app"] == "logseq":
            logseq_epoch = _seal_fresh_logseq_epoch(
                record, session, boot, service_seconds=service_seconds)
        fleet.remote_exec(record, session, f"python3 {script} commit")
        fleet.remote_exec(record, session, f"python3 {script} status | grep -F 'rollback_timer_active=False'")
        receipt = {"passed": True, "instance_id": record["instance_id"],
                   "session_id": record["session_id"], "boot_id": boot,
                   "nft_sha256": digest, "baseline": baseline["local_path"],
                   "baseline_guest_path": baseline["guest_path"],
                   "sealed": sealed["local_path"],
                   "sealed_at": datetime.now(timezone.utc).isoformat()}
        if logseq_epoch is not None:
            receipt["logseq_epoch"] = logseq_epoch
        fleet.save_new(session / "network-seal.json", receipt)
        return receipt
    except BaseException:
        if logseq_epoch is not None:
            try:
                fleet.remote_exec(record, session, _logseq_command("stop", boot=logseq_epoch["boot_id"]), timeout=30)
            except Exception:
                pass
        if applied:
            try:
                fleet.remote_exec(record, session, f"python3 {script} rollback")
            except Exception:
                pass
        raise


def verify_network(ec2, session: Path, *, minimum_remaining_seconds: int = 0) -> dict:
    """Recheck this owned instance, boot, rules, relay and egress every run."""
    minimum_remaining_seconds = _minimum_remaining_seconds(minimum_remaining_seconds)
    session = fleet.session_path(session)
    record = _owned(ec2, session)
    _restore_admin_password(session, record)
    receipt = json.loads((session / "network-seal.json").read_text())
    if receipt.get("instance_id") != record["instance_id"] or receipt.get("session_id") != record["session_id"]:
        raise ValueError("Network seal belongs to a different session")
    current_boot = fleet.remote_exec(record, session,
                                     "cat /proc/sys/kernel/random/boot_id").stdout.decode().strip()
    if current_boot != receipt["boot_id"]:
        raise ValueError("Guest boot changed; create a new sealed session")
    if receipt.get("logseq_epoch") is not None:
        return _verify_fresh_logseq_epoch(
            record, session, receipt, minimum_remaining_seconds=minimum_remaining_seconds)
    if record["app"] == "logseq" and minimum_remaining_seconds:
        raise ValueError("Logseq seal has no service deadline; a new controlled epoch is required")
    boot, digest = _guest_status(record, session)
    if boot != receipt["boot_id"] or digest != receipt["nft_sha256"]:
        raise ValueError("Guest boot or live nft rules changed; a new sealed session is required")
    status = fleet.remote_exec(record, session,
                               f"python3 {GUEST}/guest_isolation.py status").stdout.decode()
    if "table_present=True rollback_timer_active=False" not in status:
        raise ValueError("Guest firewall is absent or still on a rollback timer")
    _relay_probe(record, session)
    baseline = json.loads(Path(receipt["baseline"]).read_text())
    sealed = _probe(record, session, "sealed", receipt["baseline_guest_path"])
    _check_probe(sealed["report"], baseline)
    return {"passed": True, "instance_id": record["instance_id"],
            "boot_id": boot, "nft_sha256": digest, "checked_at": datetime.now(timezone.utc).isoformat(),
            "probe": sealed["local_path"]}


LOGSEQ_STATE = "/var/lib/swe-gui/network/logseq"


def _session_ipc_declaration(record: dict) -> dict:
    """Bind packaged Logseq policy to the fleet-verified session at runtime."""
    template = json.loads((HERE / "ipc-declaration.template.json").read_text())
    expected = {"root_dir", "executable", "executable_sha256", "app_asar",
                "app_asar_sha256", "worker_script", "revision", "qa_uid",
                "allowed_repos", "launch_cgroup"}
    if set(template) != expected:
        raise ValueError("Packaged IPC template has missing or extra keys")
    for key in ("session_id", "instance_id", "owner"):
        if not isinstance(record.get(key), str) or not record[key]:
            raise ValueError(f"Verified session lacks {key}")
    if record.get("app") != "logseq":
        raise ValueError("IPC declaration requires a Logseq session")
    return {**template, **{key: record[key] for key in
                          ("session_id", "instance_id", "owner")}}


def _logseq_command(action: str, *, boot: str, extra: list[str] | None = None) -> str:
    common = ["python3", GUEST + "/logseq_epoch.py", action,
              "--declaration", GUEST + "/ipc-declaration.json",
              "--seal", LOGSEQ_STATE + "/seal-" + boot + ".json"]
    if action != "seal":
        common += ["--registration", LOGSEQ_STATE + "/launch-" + boot + ".json"]
    return shlex.join([*common, *(extra or [])])


def _seal_fresh_logseq_epoch(record: dict, session: Path, boot: str, *,
                             service_seconds: int | None = None) -> dict:
    """Bind the first Logseq seal to the fleet-verified session and this boot."""
    service_seconds = _service_seconds(service_seconds)
    try:
        from .logseq_policy import code_hashes
    except ImportError:
        from logseq_policy import code_hashes

    if not re.fullmatch(r"[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}", boot):
        raise ValueError("Invalid current guest boot ID")
    declaration = _session_ipc_declaration(record)
    app = json.loads((HERE.parents[1] / "tasks/logseq/software/app.json").read_text())
    ipc = app.get("loopback_ipc", {})
    if (ipc.get("mode") != "owned_dynamic_graph_daemon"
            or ipc.get("host") != "127.0.0.1"
            or ipc.get("max_endpoints") != 16
            or ipc.get("max_lease_ms") != 2000
            or ipc.get("root_dir") != declaration["root_dir"]
            or ipc.get("launch_cgroup") != declaration["launch_cgroup"]):
        raise ValueError("Logseq package lacks its fixed IPC contract")
    launcher = HERE.parents[1] / "tasks/logseq/software/launcher.sh"
    if launcher.is_symlink() or not launcher.is_file():
        raise ValueError("Fixed Logseq launcher is absent")
    manifest = {"code_sha256": code_hashes(HERE),
                "launcher_sha256": hashlib.sha256(launcher.read_bytes()).hexdigest()}
    private = _private(session)
    declaration_path = private / f"ipc-declaration-{boot}.json"
    manifest_path = private / f"ipc-code-{boot}.json"
    fleet.save_new(declaration_path, declaration)
    fleet.save_new(manifest_path, manifest)
    fleet.remote_exec(record, session, shlex.join([
        "install", "-d", "-o", "root", "-g", "root", "-m", "0700", LOGSEQ_STATE]), timeout=20)
    fleet.upload_file(record, session, declaration_path, GUEST + "/ipc-declaration.json")
    fleet.upload_file(record, session, manifest_path, GUEST + "/ipc-code-manifest.json")
    seal_command = _logseq_command("seal", boot=boot, extra=[
        "--code-manifest", GUEST + "/ipc-code-manifest.json",
        "--service-seconds", str(service_seconds)])
    guest_seal = json.loads(fleet.remote_exec(record, session, seal_command, timeout=30).stdout)
    if (guest_seal.get("boot_id") != boot
            or guest_seal.get("session_id") != record["session_id"]
            or guest_seal.get("instance_id") != record["instance_id"]
            or guest_seal.get("code_sha256") != manifest["code_sha256"]
            or guest_seal.get("launcher_sha256") != manifest["launcher_sha256"]
            or guest_seal.get("service_budget_seconds") != service_seconds
            or guest_seal.get("previous_seal_sha256") is not None):
        raise ValueError("Guest initial seal differs from the package and session")
    start_command = _logseq_command("start", boot=boot, extra=[
        "--ledger", LOGSEQ_STATE + "/ledger-" + boot + ".json"])
    try:
        registration = json.loads(fleet.remote_exec(record, session, start_command, timeout=30).stdout)
        verify_command = _logseq_command("verify", boot=boot, extra=[
            "--receipt", LOGSEQ_STATE + "/verify-initial-" + boot + ".json"])
        verified = json.loads(fleet.remote_exec(record, session, verify_command, timeout=30).stdout)
    except BaseException:
        try:
            fleet.remote_exec(record, session, _logseq_command("stop", boot=boot), timeout=30)
        except Exception:
            pass
        raise
    return {"boot_id": boot, "guest_seal": guest_seal,
            "registration": registration, "initial_verification": verified}


def _verify_fresh_logseq_epoch(record: dict, session: Path, receipt: dict, *,
                               minimum_remaining_seconds: int = 0) -> dict:
    minimum_remaining_seconds = _minimum_remaining_seconds(minimum_remaining_seconds)
    epoch = receipt["logseq_epoch"]
    boot = receipt["boot_id"]
    if (epoch.get("boot_id") != boot
            or epoch.get("guest_seal", {}).get("session_id") != record["session_id"]
            or epoch.get("guest_seal", {}).get("instance_id") != record["instance_id"]):
        raise ValueError("Logseq initial seal differs from this session")
    command = _logseq_command("verify", boot=boot, extra=[
        "--receipt", LOGSEQ_STATE + "/verify-" + str(int(time.time() * 1000)) + ".json",
        "--minimum-remaining-seconds", str(minimum_remaining_seconds)])
    verified = json.loads(fleet.remote_exec(record, session, command, timeout=30).stdout)
    _check_service_remaining(verified, minimum_remaining_seconds)
    if (verified.get("policy_structure_sha256") != epoch["guest_seal"].get("policy_structure_sha256")
            or verified.get("code_sha256") != epoch["guest_seal"].get("code_sha256")):
        raise ValueError("Logseq current policy or adapter differs from its initial seal")
    status = fleet.remote_exec(record, session,
                               f"python3 {GUEST}/guest_isolation.py status", timeout=20).stdout.decode()
    if "table_present=True rollback_timer_active=False" not in status:
        raise ValueError("Guest firewall is absent or still on a rollback timer")
    _relay_probe(record, session)
    baseline = json.loads(Path(receipt["baseline"]).read_text())
    sealed = _probe(record, session, "sealed", receipt["baseline_guest_path"])
    _check_probe(sealed["report"], baseline)
    return {"passed": True, "boot_id": boot, "instance_id": record["instance_id"],
            "verification": verified, "denial_probe": sealed["local_path"],
            "checked_at": datetime.now(timezone.utc).isoformat()}
