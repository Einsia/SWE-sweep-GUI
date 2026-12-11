"""Check the Logseq DB daemon identity.

This module never changes nftables or starts Logseq. The server-list is input,
not authority. Only a root-controlled caller may use a validated identity to
request an exact, short-lived firewall lease.
"""

from __future__ import annotations

from dataclasses import dataclass
import asyncio
import hashlib
import json
import os
from pathlib import Path
import re
import stat
import time


MAX_SERVER_LIST_BYTES = 4096
MAX_ENDPOINTS = 16
MAX_CMDLINE_BYTES = 8192
MAX_HEALTH_BYTES = 4096
MAX_HEALTH_HEADER_BYTES = 8192
HEALTH_DEADLINE_SECONDS = 0.75
RESERVED_PORTS = {5000, 18443}
PID_PORT = re.compile(rb"([1-9][0-9]*)[ \t]+([1-9][0-9]*)\Z")
BOOT_ID = re.compile(r"[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}\Z")


@dataclass(frozen=True)
class Declaration:
    session_id: str
    instance_id: str
    owner: str
    root_dir: Path
    executable: Path
    executable_sha256: str
    app_asar: Path
    app_asar_sha256: str
    worker_script: str
    revision: str
    qa_uid: int
    allowed_repos: frozenset[str]
    launch_cgroup: str

    @classmethod
    def from_json(cls, path: Path) -> "Declaration":
        raw = json.loads(path.read_text(encoding="utf-8"))
        expected = {
            "session_id", "instance_id", "owner", "root_dir", "executable",
            "executable_sha256", "app_asar", "app_asar_sha256",
            "worker_script", "revision", "qa_uid", "allowed_repos",
            "launch_cgroup",
        }
        if set(raw) != expected:
            raise ValueError("IPC declaration has missing or extra keys")
        if raw["qa_uid"] != 1001 or not isinstance(raw["allowed_repos"], list):
            raise ValueError("IPC declaration must name qa and a finite graph set")
        if not 1 <= len(raw["allowed_repos"]) <= MAX_ENDPOINTS:
            raise ValueError("Graph set is empty or exceeds the endpoint bound")
        if len(set(raw["allowed_repos"])) != len(raw["allowed_repos"]):
            raise ValueError("Duplicate graph name")
        for name in raw["allowed_repos"]:
            if not isinstance(name, str) or not re.fullmatch(r"[A-Za-z0-9_-]{1,64}", name):
                raise ValueError("Invalid graph name")
        for key in ("root_dir", "executable", "app_asar"):
            if not isinstance(raw[key], str) or not raw[key].startswith("/"):
                raise ValueError(f"{key} must be absolute")
        for key in ("executable_sha256", "app_asar_sha256"):
            if not re.fullmatch(r"[0-9a-f]{64}", raw[key]):
                raise ValueError(f"Invalid {key}")
        if raw["launch_cgroup"] != "/system.slice/system-sweguilogseq.slice":
            raise ValueError("Launch cgroup must be root-registered for this task")
        return cls(**{**raw,
                      "root_dir": Path(raw["root_dir"]),
                      "executable": Path(raw["executable"]),
                      "app_asar": Path(raw["app_asar"]),
                      "allowed_repos": frozenset(raw["allowed_repos"])})


@dataclass(frozen=True)
class Endpoint:
    boot_id: str
    pid: int
    starttime: int
    uid: int
    repo: str
    root_dir: str
    port: int
    socket_inode: int
    cgroup: str
    owner_source: str


def read_boot_id(proc: Path = Path("/proc")) -> str:
    value = (proc / "sys/kernel/random/boot_id").read_text().strip()
    if not BOOT_ID.fullmatch(value):
        raise ValueError("Invalid boot ID")
    return value


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def verify_installed_files(decl: Declaration) -> None:
    for path, expected in ((decl.executable, decl.executable_sha256),
                           (decl.app_asar, decl.app_asar_sha256)):
        if path.is_symlink() or not path.is_file() or sha256_file(path) != expected:
            raise ValueError(f"Installed Logseq identity mismatch: {path}")
    if not decl.worker_script.startswith(str(decl.app_asar) + "/js/"):
        raise ValueError("Worker script is outside the pinned app.asar")


def parse_server_list(data: bytes) -> tuple[tuple[int, int], ...]:
    if len(data) > MAX_SERVER_LIST_BYTES or b"\x00" in data:
        raise ValueError("Invalid server-list size or encoding")
    lines = data.splitlines()
    if len(lines) > MAX_ENDPOINTS:
        raise ValueError("Too many server-list entries")
    entries: list[tuple[int, int]] = []
    for line in lines:
        match = PID_PORT.fullmatch(line.strip())
        if not match:
            raise ValueError("Malformed server-list entry")
        pid, port = map(int, match.groups())
        if not 1 <= pid <= 4194304 or not 1024 <= port <= 65535 or port in RESERVED_PORTS:
            raise ValueError("Invalid or reserved daemon PID/port")
        entries.append((pid, port))
    if len(set(entries)) != len(entries) or len({port for _, port in entries}) != len(entries):
        raise ValueError("Duplicate daemon entry or port")
    return tuple(entries)


def read_server_list(root_dir: Path) -> tuple[tuple[int, int], ...]:
    if root_dir.resolve(strict=True) != root_dir or root_dir.is_symlink():
        raise ValueError("Graph root path is linked or noncanonical")
    root_fd = os.open(root_dir, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
    try:
        file_fd = os.open("server-list", os.O_RDONLY | os.O_NONBLOCK | os.O_NOFOLLOW,
                          dir_fd=root_fd)
        try:
            info = os.fstat(file_fd)
            if not stat.S_ISREG(info.st_mode) or info.st_uid != 1001 or info.st_size > MAX_SERVER_LIST_BYTES:
                raise ValueError("Untrusted server-list file")
            data = os.read(file_fd, MAX_SERVER_LIST_BYTES + 1)
            return parse_server_list(data)
        finally:
            os.close(file_fd)
    finally:
        os.close(root_fd)


def parse_proc_stat(data: str) -> tuple[str, int]:
    close = data.rfind(")")
    if close < 2 or data[close + 1:close + 2] != " ":
        raise ValueError("Malformed /proc/PID/stat")
    fields = data[close + 2:].split()
    if len(fields) < 20 or fields[0] in {"Z", "X"}:
        raise ValueError("Exited daemon or short /proc/PID/stat")
    return fields[0], int(fields[19])


def parse_uids(data: str) -> tuple[int, int, int, int]:
    rows = [line.split()[1:] for line in data.splitlines() if line.startswith("Uid:")]
    if len(rows) != 1 or len(rows[0]) != 4:
        raise ValueError("Missing process UIDs")
    return tuple(map(int, rows[0]))


def live_fixed_processes(executable: Path, qa_uid: int, scope: str,
                         proc: Path = Path("/proc")) -> list[int]:
    """Find survivors from kernel process state, independent of server-list."""
    survivors = []
    for entry in proc.iterdir():
        if not entry.name.isdecimal():
            continue
        try:
            process_stat = (entry / "stat").read_text()
            close = process_stat.rfind(")")
            fields = process_stat[close + 2:].split()
            if (close < 2 or process_stat[close + 1:close + 2] != " "
                    or len(fields) < 20):
                raise ValueError("Malformed or short process stat")
            int(fields[19])  # Validate starttime before accepting an exited state.
            if fields[0] in {"Z", "X"}:
                continue
            parse_proc_stat(process_stat)
            cgroups = (entry / "cgroup").read_text().splitlines()
            paths = [line.split(":", 2)[2] for line in cgroups if line.count(":") >= 2]
            in_scope = any(path == scope or path.startswith(scope + "/")
                           for path in paths)
            if in_scope:
                survivors.append(int(entry.name))
                continue  # A known survivor must not depend on later optional reads.
            uid = parse_uids((entry / "status").read_text())[0]
            fixed_exe = False
            if uid == qa_uid:
                target = os.readlink(entry / "exe")
                fixed_exe = target in (str(executable), str(executable) + " (deleted)")
            if fixed_exe:
                survivors.append(int(entry.name))
        except FileNotFoundError as exc:
            try:
                entry.stat()
            except FileNotFoundError:
                continue  # The PID itself disappeared, not just a required field.
            except OSError as check_exc:
                raise RuntimeError(f"Process {entry.name} state is uncertain") from check_exc
            raise RuntimeError(f"Process {entry.name} state is uncertain") from exc
        except ValueError as exc:
            raise RuntimeError(f"Process {entry.name} state is uncertain") from exc
        except OSError as exc:
            raise RuntimeError(f"Process {entry.name} state is uncertain") from exc
    return sorted(survivors)


def parse_worker_argv(data: bytes, decl: Declaration) -> tuple[str, str]:
    if len(data) > MAX_CMDLINE_BYTES or not data.endswith(b"\x00"):
        raise ValueError("Invalid worker command line")
    args = [part.decode("utf-8", "strict") for part in data[:-1].split(b"\x00")]
    if len(args) not in (8, 9) or args[:2] != [str(decl.executable), decl.worker_script]:
        raise ValueError("Wrong executable or worker script")
    if args[2:3] != ["--repo"] or args[4:5] != ["--root-dir"] or args[6:7] != ["--owner-source"]:
        raise ValueError("Wrong worker arguments")
    if args[5] != str(decl.root_dir) or args[7] not in {"cli", "electron"}:
        raise ValueError("Wrong worker root or owner source")
    if len(args) == 9 and args[8] != "--create-empty-db":
        raise ValueError("Unexpected worker argument")
    if args[3] not in decl.allowed_repos:
        raise ValueError("Undeclared graph")
    return args[3], args[7]


def parse_cgroup(data: str, expected: str, *, owner_source: str = "cli",
                 registered_gui_pid: int | None = None) -> str:
    rows = [line[3:] for line in data.splitlines() if line.startswith("0::")]
    user_scope = (f"/user.slice/user-1001.slice/user@1001.service/app.slice/"
                  f"app-org.chromium.Chromium-{registered_gui_pid}.scope")
    if len(rows) != 1 or not (
        rows[0] == expected or rows[0].startswith(expected + "/") or
        (owner_source == "electron" and registered_gui_pid is not None and rows[0] == user_scope)
    ):
        raise ValueError("Daemon is outside the root-registered launch cgroup")
    return rows[0]


def parse_ppid(data: str) -> int:
    rows = [line.split()[1:] for line in data.splitlines() if line.startswith("PPid:")]
    if len(rows) != 1 or len(rows[0]) != 1 or not rows[0][0].isdigit():
        raise ValueError("Missing process parent PID")
    return int(rows[0][0])


def listening_inode(data: str, port: int, uid: int) -> int:
    matches = []
    for line in data.splitlines()[1:]:
        fields = line.split()
        if len(fields) < 10 or fields[1].split(":")[0] != "0100007F" or fields[3] != "0A":
            continue
        if int(fields[1].split(":")[1], 16) == port:
            if int(fields[7]) != uid:
                raise ValueError("Listener UID mismatch")
            matches.append(int(fields[9]))
    if len(matches) != 1 or matches[0] <= 0:
        raise ValueError("Expected one exact IPv4 loopback listener")
    return matches[0]


def inspect_candidate(decl: Declaration, pid: int, port: int, *,
                      expected_boot: str, proc: Path = Path("/proc"),
                      registered_gui: tuple[int, int] | None = None) -> Endpoint:
    if not BOOT_ID.fullmatch(expected_boot) or read_boot_id(proc) != expected_boot:
        raise ValueError("Boot changed during IPC inspection")
    process = proc / str(pid)
    _, starttime = parse_proc_stat((process / "stat").read_text())
    status = (process / "status").read_text()
    if parse_uids(status) != (decl.qa_uid,) * 4:
        raise ValueError("Daemon UID mismatch")
    exe = os.readlink(process / "exe")
    if exe != str(decl.executable) or (process / "exe").stat() != decl.executable.stat():
        raise ValueError("Daemon executable inode mismatch")
    repo, owner_source = parse_worker_argv((process / "cmdline").read_bytes(), decl)
    cgroup = parse_cgroup((process / "cgroup").read_text(), decl.launch_cgroup,
                          owner_source=owner_source,
                          registered_gui_pid=registered_gui[0] if registered_gui else None)
    if cgroup.startswith("/user.slice/"):
        if registered_gui is None or parse_ppid(status) != registered_gui[0]:
            raise ValueError("Daemon is not a direct child of the registered GUI")
        gui = proc / str(registered_gui[0])
        if (parse_proc_stat((gui / "stat").read_text())[1] != registered_gui[1]
                or parse_uids((gui / "status").read_text()) != (decl.qa_uid,) * 4
                or os.readlink(gui / "exe") != str(decl.executable)
                or (gui / "exe").stat() != decl.executable.stat()
                or parse_cgroup((gui / "cgroup").read_text(), decl.launch_cgroup,
                                owner_source="electron",
                                registered_gui_pid=registered_gui[0]) != cgroup):
            raise ValueError("Registered GUI process identity changed")
    inode = listening_inode((proc / "net/tcp").read_text(), port, decl.qa_uid)
    sockets = {os.readlink(fd) for fd in (process / "fd").iterdir()
               if fd.name.isdecimal()}
    if f"socket:[{inode}]" not in sockets:
        raise ValueError("Listener socket is not held by this daemon PID")
    if parse_proc_stat((process / "stat").read_text())[1] != starttime:
        raise ValueError("Daemon PID was reused during inspection")
    if cgroup.startswith("/user.slice/") and parse_proc_stat(
            (proc / str(registered_gui[0]) / "stat").read_text())[1] != registered_gui[1]:
        raise ValueError("Registered GUI PID was reused during inspection")
    if read_boot_id(proc) != expected_boot:
        raise ValueError("Boot changed during IPC inspection")
    return Endpoint(expected_boot, pid, starttime, decl.qa_uid, repo,
                    str(decl.root_dir), port, inode, cgroup, owner_source)


async def _health_exchange(port: int) -> bytes:
    reader, writer = await asyncio.open_connection("127.0.0.1", port,
                                                    limit=MAX_HEALTH_HEADER_BYTES)
    try:
        writer.write(b"GET /healthz HTTP/1.1\r\nHost: 127.0.0.1\r\n"
                     b"Connection: close\r\nAccept: application/json\r\n\r\n")
        await writer.drain()
        header = await reader.readuntil(b"\r\n\r\n")
        if len(header) > MAX_HEALTH_HEADER_BYTES:
            raise ValueError("Oversized daemon health headers")
        lines = header[:-4].split(b"\r\n")
        if lines[0] not in (b"HTTP/1.1 200 OK", b"HTTP/1.0 200 OK"):
            raise ValueError("Daemon health is not ready")
        fields: dict[bytes, bytes] = {}
        for line in lines[1:]:
            name, separator, value = line.partition(b":")
            if not separator or not name or name.lower() in fields:
                raise ValueError("Malformed daemon health header")
            fields[name.lower()] = value.strip().lower()
        if fields.get(b"content-type", b"").split(b";", 1)[0] != b"application/json":
            raise ValueError("Unexpected daemon health content type")
        if fields.get(b"transfer-encoding") == b"chunked":
            if b"content-length" in fields:
                raise ValueError("Conflicting daemon health framing")
            body = bytearray()
            while True:
                size_line = await reader.readuntil(b"\r\n")
                if len(size_line) > 128 or not re.fullmatch(rb"[0-9A-Fa-f]+\r\n", size_line):
                    raise ValueError("Malformed daemon health chunk")
                size = int(size_line[:-2], 16)
                if len(body) + size > MAX_HEALTH_BYTES:
                    raise ValueError("Oversized daemon health response")
                if size == 0:
                    if await reader.readexactly(2) != b"\r\n":
                        raise ValueError("Unexpected daemon health trailer")
                    break
                body.extend(await reader.readexactly(size))
                if await reader.readexactly(2) != b"\r\n":
                    raise ValueError("Malformed daemon health chunk boundary")
            return bytes(body)
        if b"transfer-encoding" in fields:
            raise ValueError("Unsupported daemon health framing")
        if b"content-length" in fields:
            length_text = fields[b"content-length"]
            if not length_text.isdigit() or int(length_text) > MAX_HEALTH_BYTES:
                raise ValueError("Invalid daemon health length")
            return await reader.readexactly(int(length_text))
        return await reader.read(MAX_HEALTH_BYTES + 1)
    finally:
        writer.close()


def verify_health(endpoint: Endpoint, decl: Declaration) -> dict:
    """Run only after a provisional lease; bound connect, headers and body."""
    deadline = time.monotonic() + HEALTH_DEADLINE_SECONDS
    remaining = deadline - time.monotonic()
    try:
        data = asyncio.run(asyncio.wait_for(_health_exchange(endpoint.port), remaining))
    except asyncio.TimeoutError as exc:
        raise ValueError("Daemon health deadline exceeded") from exc
    except (asyncio.IncompleteReadError, asyncio.LimitOverrunError) as exc:
        raise ValueError("Malformed daemon health response") from exc
    if len(data) > MAX_HEALTH_BYTES:
        raise ValueError("Oversized daemon health response")
    body = json.loads(data)
    required = {"repo": endpoint.repo, "host": "127.0.0.1", "port": endpoint.port,
                "pid": endpoint.pid, "root-dir": endpoint.root_dir,
                "revision": decl.revision, "status": "ready",
                "owner-source": endpoint.owner_source}
    if not isinstance(body, dict) or any(body.get(k) != v for k, v in required.items()):
        raise ValueError("Daemon health identity mismatch")
    return body


def lease_transaction(ports: tuple[int, ...], seconds: int) -> str:
    """Render one atomic nft batch for a preexisting exact-port set."""
    if seconds not in (1, 2) or len(ports) > MAX_ENDPOINTS or len(set(ports)) != len(ports):
        raise ValueError("Invalid lease bounds")
    if any(not 1024 <= port <= 65535 or port in RESERVED_PORTS for port in ports):
        raise ValueError("Invalid lease port")
    command = "flush set inet swe_sweep_gui_guest_egress logseq_daemon_ports\n"
    if ports:
        entries = ", ".join(f"{port} timeout {seconds}s" for port in sorted(ports))
        command += "add element inet swe_sweep_gui_guest_egress logseq_daemon_ports { " + entries + " }\n"
    return command
