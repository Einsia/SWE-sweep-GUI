"""Pure Logseq nft policy rendering and boot-seal structure checks.

Only the exact daemon-port set's element/expiry values are dynamic. Callers
must separately revalidate every live member against logseq_ipc.inspect_candidate.
No function here installs rules or grants a port.
"""

from __future__ import annotations

import hashlib
import json
from pathlib import Path


TABLE = "swe_sweep_gui_guest_egress"
PORT_SET = "logseq_daemon_ports"
MAX_ENDPOINTS = 16
MAX_LEASE_MS = 2000
CODE_FILES = ("guest_isolation.py", "logseq_ipc.py", "logseq_ipc_monitor.py",
              "logseq_policy.py", "logseq_epoch.py", "logseq_guarded_rollback.py",
              "network.py")


def code_hashes(directory: Path) -> dict[str, str]:
    hashes = {}
    for name in CODE_FILES:
        path = directory / name
        if path.is_symlink() or not path.is_file():
            raise ValueError(f"Missing fixed IPC code: {name}")
        hashes[name] = hashlib.sha256(path.read_bytes()).hexdigest()
    return hashes


def render_rules(ssh_port: int) -> str:
    if not 1 <= ssh_port <= 65535:
        raise ValueError("Invalid SSH port")
    return "\n".join([
        f"table inet {TABLE} {{",
        f"  set {PORT_SET} {{ type inet_service; flags timeout; size {MAX_ENDPOINTS}; }}",
        "  chain output {",
        "    type filter hook output priority -10; policy drop;",
        "    meta skuid 1001 oifname \"lo\" ip saddr 127.0.0.1 ip daddr 127.0.0.1 tcp dport 18443 accept",
        f"    meta skuid 1001 oifname \"lo\" ip saddr 127.0.0.1 ip daddr 127.0.0.1 ct direction original tcp dport @{PORT_SET} accept",
        f"    meta skuid 1001 oifname \"lo\" ip saddr 127.0.0.1 ip daddr 127.0.0.1 ct state established ct direction reply tcp sport @{PORT_SET} accept",
        "    meta skuid 1001 reject with icmpx type admin-prohibited",
        "    oifname \"lo\" accept",
        f"    ct state established,related tcp sport {ssh_port} accept",
        "    ip protocol udp udp sport 68 udp dport 67 accept",
        "    ip6 nexthdr udp udp sport 546 udp dport 547 accept",
        "    icmpv6 type { nd-router-solicit, nd-neighbor-solicit, nd-neighbor-advert } accept",
        "    ip daddr 169.254.169.123 udp dport 123 accept",
        "  }",
        "}",
        "",
    ])


def _objects(raw: dict) -> list[dict]:
    if not isinstance(raw, dict) or not isinstance(raw.get("nftables"), list):
        raise ValueError("Invalid nft JSON")
    return [item for item in raw["nftables"] if "metainfo" not in item]


def policy_structure(raw: dict) -> tuple[dict, list]:
    """Return a canonical structure and current set members from an nft dump."""
    entries = _objects(raw)
    if not entries or "table" not in entries[0]:
        raise ValueError("Missing nft table")
    tables = [entry["table"] for entry in entries if "table" in entry]
    sets = [entry["set"] for entry in entries if "set" in entry]
    if (len(tables) != 1 or tables[0].get("family") != "inet"
            or tables[0].get("name") != TABLE or len(sets) != 1):
        raise ValueError("Unexpected nft table or set count")
    target = sets[0]
    if (target.get("family") != "inet" or target.get("table") != TABLE
            or target.get("name") != PORT_SET or target.get("type") != "inet_service"
            or target.get("flags") != ["timeout"] or target.get("size") != MAX_ENDPOINTS):
        raise ValueError("Daemon-port set schema changed")
    if any("element" in entry for entry in entries):
        raise ValueError("Unexpected separate nft element object")
    members = target.get("elem", [])
    if not isinstance(members, list):
        raise ValueError("Invalid nft set members")
    structure = json.loads(json.dumps(entries))
    for entry in structure:
        if "set" in entry:
            entry["set"].pop("elem", None)
    return {"nftables": structure}, members


def structure_sha256(raw: dict) -> str:
    structure, _ = policy_structure(raw)
    data = json.dumps(structure, sort_keys=True, separators=(",", ":")).encode()
    return hashlib.sha256(data).hexdigest()


def validate_members(members: list, live_ports: set[int]) -> None:
    """Compare nft members with freshly inspected endpoints, never a ledger alone."""
    if len(members) > MAX_ENDPOINTS:
        raise ValueError("Too many IPC grants")
    found: set[int] = set()
    for member in members:
        if not isinstance(member, dict) or set(member) != {"elem"}:
            raise ValueError("Unexpected nft member shape")
        value = member["elem"]
        if not isinstance(value, dict) or set(value) != {"val", "timeout", "expires"}:
            raise ValueError("Unexpected nft lease shape")
        port, timeout, expires = value["val"], value["timeout"], value["expires"]
        if (not isinstance(port, int) or port in (5000, 18443)
                or not 1024 <= port <= 65535 or not isinstance(timeout, int)
                or not isinstance(expires, int) or not 0 < expires <= timeout <= MAX_LEASE_MS):
            raise ValueError("Invalid nft lease")
        if port in found:
            raise ValueError("Duplicate nft port")
        found.add(port)
    if found != live_ports:
        raise ValueError("nft members differ from newly inspected daemon sockets")


def verify_seal(baseline: dict, current: dict, *, baseline_boot: str,
                current_boot: str, freshly_inspected_ports: set[int]) -> str:
    if baseline_boot != current_boot:
        raise ValueError("Boot changed after seal")
    expected = structure_sha256(baseline)
    actual = structure_sha256(current)
    if expected != actual:
        raise ValueError("Fixed nft rule structure changed")
    _, members = policy_structure(current)
    validate_members(members, freshly_inspected_ports)
    return actual
