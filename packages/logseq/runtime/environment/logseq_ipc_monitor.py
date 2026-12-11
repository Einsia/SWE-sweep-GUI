"""Reconcile exact port leases for one sealed Logseq boot.

Guest execution requires root, a registered launch cgroup and a current boot seal.
"""

from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
import json
import math
import os
from pathlib import Path
import signal
import stat
import subprocess
import sys
import time
from uuid import uuid4

from logseq_ipc import (Declaration, Endpoint, inspect_candidate,
                        lease_transaction, parse_proc_stat, read_boot_id, read_server_list,
                        sha256_file,
                        verify_health, verify_installed_files)
from logseq_policy import (TABLE, code_hashes, policy_structure, structure_sha256,
                           validate_members, verify_seal)


POLL_SECONDS = 0.25
PROVISIONAL_LEASE_SECONDS = 2
ACTIVE_LEASE_SECONDS = 2
SERVICE_TIMING_FIELDS = ("service_started_monotonic", "service_budget_seconds",
                         "service_deadline_monotonic")
MAX_HEALTH_WORKERS = 16
NFT_TIMEOUT_SECONDS = 1
RECONCILE_DEADLINE_SECONDS = 7
NFT = "/usr/sbin/nft"
GUI_UNIT = "swe-sweep-gui-logseq-gui.service"


def nft_dump() -> dict:
    result = subprocess.run([NFT, "-j", "list", "table", "inet", TABLE],
                            capture_output=True, text=True, check=True,
                            timeout=NFT_TIMEOUT_SECONDS)
    return json.loads(result.stdout)


def nft_apply(batch: str) -> None:
    subprocess.run([NFT, "-c", "-f", "-"], input=batch, text=True,
                   capture_output=True, check=True, timeout=NFT_TIMEOUT_SECONDS)
    subprocess.run([NFT, "-f", "-"], input=batch, text=True,
                   capture_output=True, check=True, timeout=NFT_TIMEOUT_SECONDS)


def root_owned_json(path: Path) -> dict:
    parent = path.parent.lstat()
    if path.parent.is_symlink() or parent.st_uid != 0 or parent.st_mode & 0o022:
        raise ValueError("IPC state directory must be root-owned and private")
    descriptor = os.open(path, os.O_RDONLY | os.O_NONBLOCK | os.O_NOFOLLOW)
    try:
        info = os.fstat(descriptor)
        if (not stat.S_ISREG(info.st_mode) or info.st_uid != 0 or info.st_mode & 0o022
                or info.st_size > 1024 * 1024):
            raise ValueError("IPC state must be a bounded root-owned regular file")
        data = os.read(descriptor, 1024 * 1024 + 1)
    finally:
        os.close(descriptor)
    if len(data) > 1024 * 1024:
        raise ValueError("IPC state exceeds the size bound")
    return json.loads(data)


def read_seal(path: Path, decl: Declaration) -> dict:
    seal = root_owned_json(path)
    if (seal.get("session_id") != decl.session_id or seal.get("instance_id") != decl.instance_id
            or seal.get("owner") != decl.owner or seal.get("boot_id") != read_boot_id()
            or not isinstance(seal.get("baseline_nft"), dict)):
        raise ValueError("New-boot seal identity mismatch")
    if seal.get("policy_structure_sha256") != structure_sha256(seal["baseline_nft"]):
        raise ValueError("Seal baseline hash mismatch")
    if seal.get("code_sha256") != code_hashes(Path(__file__).resolve().parent):
        raise ValueError("Installed IPC code changed after sealing")
    if seal.get("launcher_sha256") != sha256_file(Path("/opt/swe-gui/bin/logseq")):
        raise ValueError("Installed Logseq launcher changed after sealing")
    return seal


def remaining_service_seconds(seal: dict, minimum_seconds: int = 0) -> float:
    """Read one boot-bound, root-controlled deadline; never extend it."""
    started = seal.get("service_started_monotonic")
    budget = seal.get("service_budget_seconds")
    deadline = seal.get("service_deadline_monotonic")
    if (type(budget) is not int or budget <= 0
            or type(started) not in (int, float) or not math.isfinite(started) or started < 0
            or type(deadline) not in (int, float) or not math.isfinite(deadline)
            or not math.isclose(deadline - started, budget, rel_tol=0, abs_tol=1e-6)
            or type(minimum_seconds) is not int or minimum_seconds < 0):
        raise ValueError("Invalid sealed Logseq service budget")
    now = time.monotonic()
    if now < started or deadline <= now:
        raise ValueError("Sealed Logseq service deadline expired or clock changed")
    remaining = deadline - now
    if remaining < minimum_seconds:
        raise ValueError("Sealed Logseq service time is insufficient for the requested trial")
    return remaining


def unit_properties(name: str) -> dict[str, str]:
    result = subprocess.run(["/bin/systemctl", "show", "--no-pager", name,
                             "-p", "ActiveState", "-p", "MainPID",
                             "-p", "ControlGroup", "-p", "InvocationID"],
                            capture_output=True, text=True, check=True, timeout=2)
    return dict(line.split("=", 1) for line in result.stdout.splitlines() if "=" in line)


def require_launch_registration(decl: Declaration, seal: dict, path: Path) -> dict:
    registration = root_owned_json(path)
    remaining_service_seconds(seal)
    if any(registration.get(key) != seal.get(key) for key in SERVICE_TIMING_FIELDS):
        raise ValueError("Launch registration service deadline differs from seal")
    if (registration.get("boot_id") != seal["boot_id"]
            or registration.get("session_id") != decl.session_id
            or registration.get("instance_id") != decl.instance_id
            or registration.get("owner") != decl.owner
            or registration.get("launch_cgroup") != decl.launch_cgroup
            or registration.get("gui_unit") != GUI_UNIT):
        raise ValueError("Launch registration identity mismatch")
    properties = unit_properties(GUI_UNIT)
    monitor = unit_properties("swe-sweep-gui-logseq-monitor.service")
    pid = registration.get("gui_pid")
    group = properties.get("ControlGroup", "")
    if (properties.get("ActiveState") != "active"
            or not isinstance(pid, int) or pid <= 0
            or properties.get("MainPID") != str(pid)
            or properties.get("InvocationID") != registration.get("gui_invocation_id")
            or not (group == decl.launch_cgroup or group.startswith(decl.launch_cgroup + "/"))
            or monitor.get("ActiveState") != "active"
            or monitor.get("InvocationID") != registration.get("monitor_invocation_id")
            or not monitor.get("ControlGroup", "").startswith(decl.launch_cgroup + "/")):
        raise ValueError("Registered GUI unit no longer owns its launch lifetime")
    _, starttime = parse_proc_stat((Path("/proc") / str(pid) / "stat").read_text())
    if starttime != registration.get("gui_starttime"):
        raise ValueError("Registered GUI PID was reused")
    return registration


def inspect_all(decl: Declaration, boot: str, registration: dict) -> tuple[Endpoint, ...]:
    try:
        entries = read_server_list(decl.root_dir)
    except FileNotFoundError:
        entries = ()
    gui = (registration["gui_pid"], registration["gui_starttime"])
    endpoints = tuple(inspect_candidate(decl, pid, port, expected_boot=boot,
                                        registered_gui=gui)
                      for pid, port in entries)
    if len({item.repo for item in endpoints}) != len(endpoints):
        raise ValueError("Multiple daemon endpoints for one declared graph")
    return endpoints


def _same_endpoints(before: tuple[Endpoint, ...], after: tuple[Endpoint, ...]) -> bool:
    return set(before) == set(after)


def write_ledger(path: Path, generation: int, endpoints: tuple[Endpoint, ...],
                 raw_nft: dict, seal: dict, *, status: str = "confirmed") -> None:
    if path.is_symlink() or path.parent.is_symlink():
        raise ValueError("IPC ledger path is linked")
    payload = {"schema": "logseq-ipc-lease-generation",
               "generation": generation, "status": status,
               "boot_id": seal["boot_id"],
               "policy_structure_sha256": seal["policy_structure_sha256"],
               "observed_at": datetime.now(timezone.utc).isoformat(),
               "endpoints": [vars(item) for item in endpoints],
               "nft_raw": raw_nft}
    temporary = path.with_name(path.name + ".pending-" + uuid4().hex)
    descriptor = os.open(temporary, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    try:
        with os.fdopen(descriptor, "w", encoding="utf-8") as stream:
            json.dump(payload, stream, sort_keys=True)
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(temporary, path)
        parent_fd = os.open(path.parent, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
        try:
            os.fsync(parent_fd)
        finally:
            os.close(parent_fd)
    finally:
        temporary.unlink(missing_ok=True)


def reconcile_once(decl: Declaration, seal: dict, ledger: Path, generation: int,
                   registration: Path) -> tuple[Endpoint, ...]:
    boot = seal["boot_id"]
    deadline = time.monotonic() + RECONCILE_DEADLINE_SECONDS

    def within_budget() -> None:
        if time.monotonic() >= deadline:
            raise ValueError("Daemon reconciliation exceeded the discovery budget")

    launch = require_launch_registration(decl, seal, registration)
    before_rules = nft_dump()
    if structure_sha256(before_rules) != seal["policy_structure_sha256"]:
        raise ValueError("Fixed nft structure changed; no lease update allowed")
    candidates = inspect_all(decl, boot, launch)
    require_launch_registration(decl, seal, registration)
    if not _same_endpoints(candidates, inspect_all(decl, boot, launch)):
        raise ValueError("Daemon identity changed before provisional lease")
    within_budget()
    provisional = lease_transaction(tuple(item.port for item in candidates),
                                    PROVISIONAL_LEASE_SECONDS)
    nft_apply(provisional)
    try:
        with ThreadPoolExecutor(max_workers=MAX_HEALTH_WORKERS) as pool:
            list(pool.map(lambda endpoint: verify_health(endpoint, decl), candidates))
        within_budget()
        confirmed = inspect_all(decl, boot, launch)
        if not _same_endpoints(candidates, confirmed):
            raise ValueError("Daemon identity changed during health check")
        if not _same_endpoints(confirmed, inspect_all(decl, boot, launch)):
            raise ValueError("Daemon identity changed before active lease")
        require_launch_registration(decl, seal, registration)
        within_budget()
        nft_apply(lease_transaction(tuple(item.port for item in confirmed),
                                    ACTIVE_LEASE_SECONDS))
        after_rules = nft_dump()
        verify_seal(seal["baseline_nft"], after_rules,
                    baseline_boot=boot, current_boot=read_boot_id(),
                    freshly_inspected_ports={item.port for item in confirmed})
        within_budget()
        write_ledger(ledger, generation, confirmed, after_rules, seal)
        return confirmed
    except BaseException:
        if structure_sha256(nft_dump()) == seal["policy_structure_sha256"]:
            nft_apply(lease_transaction((), ACTIVE_LEASE_SECONDS))
        raise


def verify_current(decl: Declaration, seal: dict, registration: Path) -> tuple[Endpoint, ...]:
    launch = require_launch_registration(decl, seal, registration)
    endpoints = inspect_all(decl, seal["boot_id"], launch)
    current = nft_dump()
    verify_seal(seal["baseline_nft"], current,
                baseline_boot=seal["boot_id"], current_boot=read_boot_id(),
                freshly_inspected_ports={item.port for item in endpoints})
    _, members = policy_structure(current)
    validate_members(members, {item.port for item in endpoints})
    return endpoints


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--declaration", type=Path, required=True)
    parser.add_argument("--seal", type=Path, required=True)
    parser.add_argument("--ledger", type=Path, required=True)
    parser.add_argument("--registration", type=Path, required=True)
    parser.add_argument("--once", action="store_true")
    args = parser.parse_args()
    if os.geteuid() != 0:
        raise PermissionError("IPC reconciler requires root")
    root_owned_json(args.declaration)
    decl = Declaration.from_json(args.declaration)
    verify_installed_files(decl)
    seal = read_seal(args.seal, decl)
    if (not args.ledger.parent.is_dir() or args.ledger.parent.stat().st_uid != 0
            or args.ledger.parent.stat().st_mode & 0o022):
        raise ValueError("IPC ledger directory must exist and be root-owned")
    stopping = False

    def stop(_signal, _frame):
        nonlocal stopping
        stopping = True

    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)
    remaining_service_seconds(seal)
    deadline = seal["service_deadline_monotonic"]
    generation = 0
    try:
        while not stopping and time.monotonic() < deadline:
            generation += 1
            try:
                reconcile_once(decl, seal, args.ledger, generation, args.registration)
            except (OSError, ValueError, subprocess.CalledProcessError) as exc:
                if read_boot_id() != seal["boot_id"]:
                    raise
                current = nft_dump()
                if structure_sha256(current) != seal["policy_structure_sha256"]:
                    raise
                nft_apply(lease_transaction((), ACTIVE_LEASE_SECONDS))
                write_ledger(args.ledger, generation, (), nft_dump(), seal,
                             status="rejected")
                print(f"IPC candidate rejected: {exc}", file=sys.stderr)
                if args.once:
                    raise
            if args.once:
                return
            time.sleep(POLL_SECONDS)
    finally:
        if read_boot_id() == seal["boot_id"] and structure_sha256(nft_dump()) == seal["policy_structure_sha256"]:
            nft_apply(lease_transaction((), ACTIVE_LEASE_SECONDS))


if __name__ == "__main__":
    main()
