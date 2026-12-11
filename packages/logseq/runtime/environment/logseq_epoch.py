"""Root-only Logseq boot seal and registered Logseq launch.

No action in this module is called by an ordinary qa process. The host
controller must bind the verified session and volumes before using it.
"""

from __future__ import annotations

import argparse
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import stat
import subprocess
import time

from logseq_ipc import (Declaration, live_fixed_processes, parse_proc_stat, parse_uids,
                        read_boot_id, sha256_file, verify_installed_files)
from logseq_ipc_monitor import (GUI_UNIT, nft_dump, read_seal,
                                require_launch_registration, root_owned_json,
                                unit_properties, verify_current, SERVICE_TIMING_FIELDS,
                                remaining_service_seconds)
from logseq_policy import (code_hashes, policy_structure, structure_sha256,
                           validate_members, verify_seal)


HERE = Path(__file__).resolve().parent
SYSTEMD_RUN = "/usr/bin/systemd-run"
SYSTEMCTL = "/bin/systemctl"
SLICE = "system-sweguilogseq.slice"
SLICE_CGROUP = "/system.slice/" + SLICE
MONITOR_UNIT = "swe-sweep-gui-logseq-monitor.service"
CLI_UNIT = "swe-sweep-gui-logseq-cli.service"
RUN_DIR = Path("/run/swe-sweep-gui-logseq")
ACTIVE_MARKER = RUN_DIR / "active"
MAX_CLI_SECONDS = 90


def utc() -> str:
    return datetime.now(timezone.utc).isoformat()


def require_root() -> None:
    if os.geteuid() != 0:
        raise PermissionError("Logseq epoch actions require root")


def root_directory(path: Path, *, create: bool = False, mode: int = 0o700) -> None:
    if create:
        path.mkdir(parents=True, mode=mode, exist_ok=True)
    info = path.lstat()
    if not stat.S_ISDIR(info.st_mode) or info.st_uid != 0 or info.st_mode & 0o022:
        raise ValueError("IPC state directory is not root-controlled")
    if create and stat.S_IMODE(info.st_mode) != mode:
        os.chmod(path, mode)


def write_new(path: Path, payload: dict, *, mode: int = 0o600) -> None:
    root_directory(path.parent)
    descriptor = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, mode)
    try:
        with os.fdopen(descriptor, "w", encoding="utf-8") as output:
            json.dump(payload, output, indent=2, sort_keys=True)
            output.write("\n")
            output.flush()
            os.fsync(output.fileno())
    finally:
        directory = os.open(path.parent, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
        try:
            os.fsync(directory)
        finally:
            os.close(directory)


def load_declaration(path: Path) -> Declaration:
    root_owned_json(path)
    declaration = Declaration.from_json(path)
    if declaration.launch_cgroup != SLICE_CGROUP:
        raise ValueError("Logseq launch cgroup is not the fixed root slice")
    verify_installed_files(declaration)
    return declaration


def seal_epoch(declaration_path: Path, previous_path: Path | None, manifest_path: Path,
               seal_path: Path, *, service_seconds: int) -> dict:
    require_root()
    if type(service_seconds) is not int or service_seconds <= 0:
        raise ValueError("Logseq service budget must be positive whole seconds")
    declaration = load_declaration(declaration_path)
    expected = root_owned_json(manifest_path)
    actual = code_hashes(HERE)
    launcher_hash = sha256_file(Path("/opt/swe-gui/bin/logseq"))
    if (expected != {"code_sha256": actual, "launcher_sha256": launcher_hash}):
        raise ValueError("Installed adapter differs from host-reviewed code manifest")
    boot = read_boot_id()
    previous_hash = None
    if previous_path is not None:
        previous = root_owned_json(previous_path)
        if (previous.get("session_id") != declaration.session_id
                or previous.get("instance_id") != declaration.instance_id
                or previous.get("boot_id") == boot):
            raise ValueError("Prior immutable seal does not bind a distinct boot")
        previous_hash = hashlib.sha256(previous_path.read_bytes()).hexdigest()
    raw = nft_dump()
    _, members = policy_structure(raw)
    validate_members(members, set())
    service_started = time.monotonic()
    payload = {
        "schema": "logseq-ipc-boot-seal",
        "service_started_monotonic": service_started,
        "service_budget_seconds": service_seconds,
        "service_deadline_monotonic": service_started + service_seconds,
        "session_id": declaration.session_id,
        "instance_id": declaration.instance_id,
        "owner": declaration.owner,
        "boot_id": boot,
        "previous_seal_sha256": previous_hash,
        "declaration_sha256": hashlib.sha256(declaration_path.read_bytes()).hexdigest(),
        "code_sha256": actual,
        "launcher_sha256": launcher_hash,
        "baseline_nft": raw,
        "policy_structure_sha256": structure_sha256(raw),
        "created_at": utc(),
    }
    root_directory(seal_path.parent, create=True)
    write_new(seal_path, payload)
    return payload


def load_context(declaration_path: Path, seal_path: Path) -> tuple[Declaration, dict]:
    declaration = load_declaration(declaration_path)
    seal = read_seal(seal_path, declaration)
    if seal.get("schema") != "logseq-ipc-boot-seal":
        raise ValueError("Unknown current-boot seal schema")
    if seal.get("declaration_sha256") != hashlib.sha256(declaration_path.read_bytes()).hexdigest():
        raise ValueError("Declaration changed after sealing")
    return declaration, seal


def _systemd_run(unit: str, *, user: str | None, command: list[str], seal: dict) -> None:
    remaining = remaining_service_seconds(seal)
    argv = [SYSTEMD_RUN, "--unit=" + unit.removesuffix(".service"),
            "--slice=" + SLICE, "--collect", "--property=KillMode=control-group",
            "--property=RuntimeMaxSec=" + format(remaining, ".6f") + "s"]
    if user:
        argv += ["--uid=" + user, "--property=WorkingDirectory=/home/qa",
                 "--setenv=HOME=/home/qa", "--setenv=DISPLAY=:0",
                 "--setenv=XAUTHORITY=/run/user/1001/gdm/Xauthority",
                 "--setenv=XDG_RUNTIME_DIR=/run/user/1001",
                 "--setenv=DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1001/bus"]
    subprocess.run([*argv, *command], check=True, capture_output=True, text=True, timeout=10)


def _wait_unit(name: str) -> dict[str, str]:
    deadline = time.monotonic() + 5
    while time.monotonic() < deadline:
        properties = unit_properties(name)
        if (properties.get("ActiveState") == "active"
                and int(properties.get("MainPID", "0")) > 0
                and properties.get("ControlGroup", "").startswith(SLICE_CGROUP + "/")
                and properties.get("InvocationID")):
            return properties
        time.sleep(0.1)
    raise ValueError(f"Registered unit did not enter the fixed root slice: {name}")


def _stop_matching_unit(name: str, expected_invocation: str | None,
                        *, previous_invocation: str | None = None) -> str:
    """Stop only a live unit whose invocation is bound to this launch."""
    current = unit_properties(name)
    if (current.get("ActiveState") in ("inactive", "failed", "")
            and int(current.get("MainPID", "0")) == 0):
        return "absent"
    invocation = current.get("InvocationID", "")
    group = current.get("ControlGroup", "")
    if (not invocation or not group.startswith(SLICE_CGROUP + "/")
            or (expected_invocation is not None and invocation != expected_invocation)
            or (expected_invocation is None and
                (previous_invocation is None or invocation == previous_invocation))):
        raise ValueError(f"{name}: live unit identity is unconfirmed; left untouched")
    try:
        done = subprocess.run([SYSTEMCTL, "stop", name], check=False,
                              capture_output=True, timeout=10)
    except subprocess.TimeoutExpired as exc:
        raise TimeoutError(f"{name}: stop timed out; final state unknown") from exc
    after = unit_properties(name)
    if (done.returncode or after.get("ActiveState") not in ("inactive", "failed", "")
            or int(after.get("MainPID", "0")) != 0):
        raise RuntimeError(f"{name}: stop completion unconfirmed")
    return "stopped"


def start_registered(declaration_path: Path, seal_path: Path,
                     registration_path: Path, ledger_path: Path) -> dict:
    require_root()
    declaration, seal = load_context(declaration_path, seal_path)
    if registration_path.exists() or ACTIVE_MARKER.exists():
        raise ValueError("A launch registration already exists")
    prior_units = {}
    for unit in (MONITOR_UNIT, GUI_UNIT, CLI_UNIT):
        properties = unit_properties(unit)
        if (properties.get("ActiveState") not in ("inactive", "failed", "")
                or int(properties.get("MainPID", "0")) != 0):
            raise ValueError(f"Prior task unit is still running: {unit}")
        prior_units[unit] = properties.get("InvocationID", "")
    root_directory(registration_path.parent, create=True)
    root_directory(ledger_path.parent, create=True)
    root_directory(RUN_DIR, create=True, mode=0o755)
    monitor_attempted = gui_attempted = False
    launched_invocations = {}
    try:
        monitor_attempted = True
        _systemd_run(MONITOR_UNIT, user=None, seal=seal, command=[
            "/usr/bin/python3", str(HERE / "logseq_ipc_monitor.py"),
            "--declaration", str(declaration_path), "--seal", str(seal_path),
            "--registration", str(registration_path), "--ledger", str(ledger_path)])
        launched_invocations[MONITOR_UNIT] = _wait_unit(MONITOR_UNIT)["InvocationID"]
        gui_attempted = True
        _systemd_run(GUI_UNIT, user="qa", seal=seal, command=["/opt/swe-gui/bin/logseq"])
        properties = _wait_unit(GUI_UNIT)
        launched_invocations[GUI_UNIT] = properties["InvocationID"]
        pid = int(properties["MainPID"])
        _, starttime = parse_proc_stat((Path("/proc") / str(pid) / "stat").read_text())
        if parse_uids((Path("/proc") / str(pid) / "status").read_text()) != (1001,) * 4:
            raise ValueError("Registered GUI UID mismatch")
        if (Path("/proc") / str(pid) / "exe").stat() != declaration.executable.stat():
            raise ValueError("Registered GUI executable mismatch")
        if parse_proc_stat((Path("/proc") / str(pid) / "stat").read_text())[1] != starttime:
            raise ValueError("Registered GUI PID changed during inspection")
        registration = {
            "schema": "logseq-root-launch", "boot_id": seal["boot_id"],
            "session_id": declaration.session_id, "instance_id": declaration.instance_id,
            "owner": declaration.owner, "launch_cgroup": declaration.launch_cgroup,
            "gui_unit": GUI_UNIT, "gui_pid": pid, "gui_starttime": starttime,
            "gui_invocation_id": properties["InvocationID"],
            "monitor_unit": MONITOR_UNIT,
            "monitor_invocation_id": _wait_unit(MONITOR_UNIT)["InvocationID"],
            "ledger_path": str(ledger_path),
            "created_at": utc(),
            **{key: seal[key] for key in SERVICE_TIMING_FIELDS},
        }
        remaining_service_seconds(seal)
        write_new(registration_path, registration)
        write_new(ACTIVE_MARKER, {"boot_id": seal["boot_id"],
                                  "registration": str(registration_path)}, mode=0o644)
        return registration
    except BaseException as exc:
        ACTIVE_MARKER.unlink(missing_ok=True)
        cleanup = {}
        for attempted, unit in ((gui_attempted, GUI_UNIT),
                                (monitor_attempted, MONITOR_UNIT)):
            if attempted:
                try:
                    cleanup[unit] = _stop_matching_unit(
                        unit, launched_invocations.get(unit),
                        previous_invocation=prior_units[unit])
                except Exception as stop_exc:
                    cleanup[unit] = f"uncertain: {type(stop_exc).__name__}: {stop_exc}"
        raise RuntimeError(f"Launch failed; bounded cleanup={cleanup}") from exc


def verify_registered(declaration_path: Path, seal_path: Path,
                      registration_path: Path, receipt_path: Path,
                      *, minimum_remaining_seconds: int = 0) -> dict:
    require_root()
    declaration, seal = load_context(declaration_path, seal_path)
    remaining_service_seconds(seal, minimum_remaining_seconds)
    registration = require_launch_registration(declaration, seal, registration_path)
    monitor = unit_properties(MONITOR_UNIT)
    if (monitor.get("ActiveState") != "active"
            or monitor.get("InvocationID") != registration.get("monitor_invocation_id")
            or not monitor.get("ControlGroup", "").startswith(SLICE_CGROUP + "/")):
        raise ValueError("Registered monitor is inactive or moved")
    ledger_path = Path(registration.get("ledger_path", ""))
    if not ledger_path.is_absolute() or ledger_path.parent != registration_path.parent:
        raise ValueError("Registered ledger path is not task-local")
    deadline = time.monotonic() + 3
    while True:
        try:
            ledger = root_owned_json(ledger_path)
        except FileNotFoundError:
            if time.monotonic() >= deadline:
                raise ValueError("No current-boot lease generation receipt")
            time.sleep(0.1)
            continue
        if (ledger.get("boot_id") != seal["boot_id"]
                or ledger.get("policy_structure_sha256") != seal["policy_structure_sha256"]
                or not isinstance(ledger.get("generation"), int)):
            raise ValueError("Lease ledger differs from sealed boot")
        observed = datetime.fromisoformat(ledger.get("observed_at", ""))
        age = (datetime.now(timezone.utc) - observed).total_seconds()
        if ledger.get("status") == "confirmed" and 0 <= age < 1.5:
            endpoints = verify_current(declaration, seal, registration_path)
            if ledger.get("endpoints") == [vars(item) for item in endpoints]:
                break
        if time.monotonic() >= deadline:
            raise ValueError("No confirmed lease generation matches current endpoints")
        time.sleep(0.1)
    monitor = unit_properties(MONITOR_UNIT)
    if (monitor.get("ActiveState") != "active"
            or monitor.get("InvocationID") != registration.get("monitor_invocation_id")
            or not monitor.get("ControlGroup", "").startswith(SLICE_CGROUP + "/")):
        raise ValueError("Registered monitor changed before receipt")
    endpoints = verify_current(declaration, seal, registration_path)
    raw = nft_dump()
    verify_seal(seal["baseline_nft"], raw,
                baseline_boot=seal["boot_id"], current_boot=read_boot_id(),
                freshly_inspected_ports={item.port for item in endpoints})
    if (ledger.get("endpoints") != [vars(item) for item in endpoints]
            or structure_sha256(ledger["nft_raw"]) != seal["policy_structure_sha256"]):
        raise ValueError("Lease ledger differs from final live endpoints or structure")
    _, archived_members = policy_structure(ledger["nft_raw"])
    validate_members(archived_members, {item.port for item in endpoints})
    if (datetime.now(timezone.utc) - datetime.fromisoformat(ledger["observed_at"])).total_seconds() >= 1.5:
        raise ValueError("Lease generation expired before receipt")
    receipt = {
        "schema": "logseq-ipc-verification", "boot_id": seal["boot_id"],
        "session_id": declaration.session_id, "instance_id": declaration.instance_id,
        "policy_structure_sha256": structure_sha256(raw),
        "code_sha256": seal["code_sha256"],
        "nft_raw": raw, "endpoints": [vars(item) for item in endpoints],
        "lease_generation": ledger["generation"],
        "lease_status": ledger["status"],
        "lease_nft_raw": ledger["nft_raw"],
        "checked_at": utc(),
        **{key: seal[key] for key in SERVICE_TIMING_FIELDS},
        "service_remaining_seconds": remaining_service_seconds(seal, minimum_remaining_seconds),
    }
    write_new(receipt_path, receipt)
    return receipt


def stop_registered(declaration_path: Path, seal_path: Path,
                    registration_path: Path) -> dict:
    require_root()
    declaration, seal = load_context(declaration_path, seal_path)
    registration = root_owned_json(registration_path)
    if (registration.get("boot_id") != seal["boot_id"]
            or registration.get("session_id") != declaration.session_id
            or registration.get("instance_id") != declaration.instance_id):
        raise ValueError("Stop registration does not match this boot/session")
    ACTIVE_MARKER.unlink(missing_ok=True)
    failures = []
    outcomes = {}
    for unit, key in ((CLI_UNIT, "cli_invocation_id"),
                      (GUI_UNIT, "gui_invocation_id"),
                      (MONITOR_UNIT, "monitor_invocation_id")):
        try:
            outcomes[unit] = _stop_matching_unit(unit, registration.get(key))
        except Exception as exc:
            outcomes[unit] = f"uncertain: {type(exc).__name__}: {exc}"
            failures.append(f"{unit}: {outcomes[unit]}")
    time.sleep(2.1)
    for unit in (CLI_UNIT, GUI_UNIT, MONITOR_UNIT):
        try:
            properties = unit_properties(unit)
            if (properties.get("ActiveState") not in ("inactive", "failed", "")
                    or int(properties.get("MainPID", "0")) != 0):
                failures.append(f"{unit}: still running after stop")
        except Exception as exc:
            failures.append(f"{unit}: final status unknown: {exc}")
    try:
        live_workers = live_fixed_processes(declaration.executable,
                                            declaration.qa_uid, SLICE_CGROUP)
        if live_workers:
            failures.append(f"Fixed Logseq processes remain: {live_workers}")
    except Exception as exc:
        failures.append(f"Graph daemon stop status unknown: {exc}")
    raw = nft_dump()
    if structure_sha256(raw) != seal["policy_structure_sha256"]:
        raise ValueError("Policy structure changed while stopping")
    _, members = policy_structure(raw)
    validate_members(members, set())
    if failures:
        raise RuntimeError("Task unit stop is unconfirmed: " + "; ".join(failures))
    return {"boot_id": seal["boot_id"], "stopped_units": [CLI_UNIT, GUI_UNIT, MONITOR_UNIT],
            "unit_outcomes": outcomes, "lease_members": [], "checked_at": utc()}


def run_registered_cli(declaration_path: Path, seal_path: Path,
                       registration_path: Path, argv: list[str]) -> dict:
    """Run the fixed CLI in the registered slice; never a qa-selected shell."""
    require_root()
    declaration, seal = load_context(declaration_path, seal_path)
    require_launch_registration(declaration, seal, registration_path)
    if not argv or len(argv) > 32 or any(not arg or "\x00" in arg for arg in argv):
        raise ValueError("CLI argument vector is absent or unbounded")
    unit = CLI_UNIT.removesuffix(".service")
    properties = unit_properties(CLI_UNIT)
    if (properties.get("ActiveState") not in ("inactive", "failed", "")
            or int(properties.get("MainPID", "0")) != 0):
        raise ValueError("A registered CLI unit is already running")
    previous_invocation = properties.get("InvocationID", "")
    command = [SYSTEMD_RUN, "--unit=" + unit, "--slice=" + SLICE,
               "--collect", "--wait", "--pipe", "--uid=qa",
               "--property=KillMode=control-group",
               "--property=RuntimeMaxSec=" + str(MAX_CLI_SECONDS),
               "--property=WorkingDirectory=/home/qa",
               "--setenv=HOME=/home/qa",
               "--setenv=ELECTRON_RUN_AS_NODE=1",
               "/opt/swe-gui/apps/logseq/runtime/logseq",
               "/opt/swe-gui/apps/logseq/runtime/resources/app.asar/js/logseq-cli.js",
               *argv]
    try:
        result = subprocess.run(command, capture_output=True, text=True,
                                check=False, timeout=MAX_CLI_SECONDS + 10)
    except BaseException as exc:
        try:
            outcome = _stop_matching_unit(CLI_UNIT, None,
                                          previous_invocation=previous_invocation)
        except Exception as stop_exc:
            raise RuntimeError(
                f"CLI launch interrupted; scoped unit cleanup unconfirmed: {stop_exc}") from exc
        raise RuntimeError(f"CLI launch interrupted; scoped cleanup={outcome}") from exc
    require_launch_registration(declaration, seal, registration_path)
    return {"boot_id": seal["boot_id"], "unit": unit,
            "argv": argv, "exit_code": result.returncode,
            "stdout": result.stdout, "stderr": result.stderr,
            "completed_at": utc()}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("seal", "start", "verify", "stop", "cli"))
    parser.add_argument("--declaration", type=Path, required=True)
    parser.add_argument("--seal", type=Path, required=True)
    parser.add_argument("--previous", type=Path)
    parser.add_argument("--code-manifest", type=Path)
    parser.add_argument("--registration", type=Path)
    parser.add_argument("--ledger", type=Path)
    parser.add_argument("--receipt", type=Path)
    parser.add_argument("--cli-argv-json", type=Path)
    parser.add_argument("--service-seconds", type=int)
    parser.add_argument("--minimum-remaining-seconds", type=int, default=0)
    args = parser.parse_args()
    if args.action == "seal":
        if not args.code_manifest or args.service_seconds is None:
            parser.error("seal requires --code-manifest and --service-seconds")
        result = seal_epoch(args.declaration, args.previous, args.code_manifest, args.seal,
                            service_seconds=args.service_seconds)
    else:
        if not args.registration:
            parser.error("start/verify/stop require --registration")
        if args.action == "start":
            if not args.ledger:
                parser.error("start requires --ledger")
            result = start_registered(args.declaration, args.seal,
                                      args.registration, args.ledger)
        elif args.action == "verify":
            if not args.receipt:
                parser.error("verify requires --receipt")
            result = verify_registered(args.declaration, args.seal,
                                       args.registration, args.receipt,
                                       minimum_remaining_seconds=args.minimum_remaining_seconds)
        elif args.action == "stop":
            result = stop_registered(args.declaration, args.seal, args.registration)
        else:
            if not args.cli_argv_json:
                parser.error("cli requires --cli-argv-json")
            raw = root_owned_json(args.cli_argv_json)
            if not isinstance(raw, list) or not all(isinstance(arg, str) for arg in raw):
                raise ValueError("CLI arguments must be a root-owned JSON string array")
            result = run_registered_cli(args.declaration, args.seal,
                                        args.registration, raw)
    print(json.dumps(result, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
