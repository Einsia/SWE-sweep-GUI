"""Session-scoped model relay and live guest egress gate."""
from __future__ import annotations

from contextlib import contextmanager
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import secrets
import shlex
import socket
import subprocess
import sys
import time

try:
    from .. import fleet
    from ..backends import normalize_backend, load_provider, backend_spec
    from .local_ipc import declared_ports
except ImportError:
    import fleet
    from backends import normalize_backend, load_provider, backend_spec
    from environment.local_ipc import declared_ports


HERE = Path(__file__).resolve().parent
GUEST = "/opt/swe-gui/network"
QA_CHECKS = "/home/qa/network-checks"
RELAY_HOST = "swe-sweep-gui-model-relay.test"
RELAY_PORT = 18443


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
    local = checks.get("local_port_5000_closed")
    if not isinstance(local, dict):
        raise ValueError("Guest TCP 5000 probe is missing")
    addresses = local.get("addresses")
    if not isinstance(addresses, dict) or not {"127.0.0.1", "::1"}.issubset(addresses):
        raise ValueError("Guest TCP 5000 probe lacks required local addresses")
    closed = {"closed", "ipv6_unavailable"}
    blocked = {"blocked_by_policy", "network_unreachable"}
    if addresses.get("127.0.0.1") == "ipv6_unavailable" or any(
        (not isinstance(address, str) or not isinstance(value, str)
         or value not in closed | blocked or (value == "ipv6_unavailable" and address != "::1"))
        for address, value in addresses.items()
    ):
        raise ValueError("Guest TCP 5000 probe found an open or indeterminate address")
    status = local.get("status")
    expected_status = "blocked" if any(value in blocked for value in addresses.values()) else "passed"
    if status != expected_status:
        raise ValueError("Guest TCP 5000 probe status disagrees with address results")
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


def seal_network(ec2, session: Path) -> dict:
    """Seal only after app, GUI and agent are installed; commit after live checks."""
    session = fleet.session_path(session)
    record = _owned(ec2, session)
    local_ports = declared_ports(HERE.parents[1], record["app"])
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
    try:
        fleet.remote_exec(record, session, shlex.join(
            ["python3", script, "apply",
             *(arg for port in local_ports for arg in ("--allow-local-port", str(port)))]))
        applied = True
        fleet.remote_exec(record, session, f"python3 {script} status | grep -F 'rollback_timer_active=True'")
        _relay_probe(record, session)
        sealed = _probe(record, session, "sealed", baseline["guest_path"])
        _check_probe(sealed["report"], baseline["report"])
        boot, digest = _guest_status(record, session)
        fleet.remote_exec(record, session, f"python3 {script} commit")
        fleet.remote_exec(record, session, f"python3 {script} status | grep -F 'rollback_timer_active=False'")
        receipt = {"passed": True, "instance_id": record["instance_id"],
                   "session_id": record["session_id"], "boot_id": boot,
                   "nft_sha256": digest, "loopback_tcp_ports": list(local_ports),
                   "baseline": baseline["local_path"],
                   "baseline_guest_path": baseline["guest_path"],
                   "sealed": sealed["local_path"],
                   "sealed_at": datetime.now(timezone.utc).isoformat()}
        fleet.save_new(session / "network-seal.json", receipt)
        return receipt
    except BaseException:
        if applied:
            try:
                fleet.remote_exec(record, session, f"python3 {script} rollback")
            except Exception:
                pass
        raise


def verify_network(ec2, session: Path) -> dict:
    """Recheck this owned instance, boot, rules, relay and egress every run."""
    session = fleet.session_path(session)
    record = _owned(ec2, session)
    local_ports = declared_ports(HERE.parents[1], record["app"])
    _restore_admin_password(session, record)
    receipt = json.loads((session / "network-seal.json").read_text())
    if receipt.get("instance_id") != record["instance_id"] or receipt.get("session_id") != record["session_id"]:
        raise ValueError("Network seal belongs to a different session")
    if receipt.get("loopback_tcp_ports") != list(local_ports):
        raise ValueError("Loopback IPC declaration changed after sealing")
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
