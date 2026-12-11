#!/usr/bin/env python3
"""Install one disposable guest OUTPUT table with a timed rollback."""

import argparse
import ipaddress
import os
from pathlib import Path
import shutil
import subprocess
import sys


TABLE = "swe_sweep_gui_guest_egress"
ROLLBACK_UNIT = "swe-sweep-gui-guest-egress-rollback"
STUBS = {"127.0.0.53", "127.0.0.54", "127.0.0.1", "::1"}


def run(argv, *, input_text=None, check=True):
    return subprocess.run(argv, input=input_text, text=True, check=check)


def nameservers(path):
    result = set()
    for line in path.read_text().splitlines():
        fields = line.split("#", 1)[0].split()
        if len(fields) < 2 or fields[0] != "nameserver":
            continue
        address = ipaddress.ip_address(fields[1])
        if address.is_unspecified or address.is_multicast:
            raise ValueError(f"Unusable DNS server in {path}: {address}")
        result.add(str(address))
    return result


def upstream_dns():
    configured = nameservers(Path("/etc/resolv.conf"))
    if not configured:
        raise ValueError("/etc/resolv.conf contains no nameservers")
    upstream = configured - STUBS
    if configured & STUBS:
        resolved = Path("/run/systemd/resolve/resolv.conf")
        if not resolved.is_file():
            raise ValueError("Resolver stub found but its upstream file is unavailable")
        upstream |= nameservers(resolved) - STUBS
    if not upstream:
        raise ValueError("No non-loopback DNS upstream found")
    return sorted(upstream, key=lambda value: (ipaddress.ip_address(value).version, value))


def rules(ssh_port, local_ports, allow_system_dns=False):
    if len(set(local_ports)) != len(local_ports):
        raise ValueError("Extra local ports must be unique")
    lines = [
        f"table inet {TABLE} {{",
        "  chain output {",
        "    type filter hook output priority -10; policy drop;",
        "    meta skuid 1001 ip daddr 127.0.0.1 tcp dport 18443 accept",
    ]
    for port in local_ports:
        if not 1 <= port <= 65535:
            raise ValueError("Extra local ports must be in 1..65535")
        if port in (18443, 5000):
            raise ValueError("Extra local ports cannot include relay port 18443 or blocked port 5000")
        lines.append(f"    meta skuid 1001 ip daddr 127.0.0.1 tcp dport {port} accept")
    reply_ports = ", ".join(str(port) for port in (18443, *local_ports))
    lines += [
        f"    meta skuid 1001 oifname \"lo\" ip saddr 127.0.0.1 ip daddr 127.0.0.1 tcp sport {{ {reply_ports} }} ct direction reply ct state established accept",
        "    meta skuid 1001 reject with icmpx type admin-prohibited",
        "    oifname \"lo\" accept",
        f"    ct state established,related tcp sport {ssh_port} accept",
        "    ip protocol udp udp sport 68 udp dport 67 accept",
        "    ip6 nexthdr udp udp sport 546 udp dport 547 accept",
        "    icmpv6 type { nd-router-solicit, nd-neighbor-solicit, nd-neighbor-advert } accept",
        "    ip daddr 169.254.169.123 udp dport 123 accept",
    ]
    if allow_system_dns:
        for address in upstream_dns():
            family = "ip" if ipaddress.ip_address(address).version == 4 else "ip6"
            for protocol in ("udp", "tcp"):
                lines.append(f"    {family} daddr {address} {protocol} dport 53 accept")
    lines += ["  }", "}"]
    return "\n".join(lines) + "\n"


def table_exists(nft):
    return run([nft, "list", "table", "inet", TABLE], check=False).returncode == 0


def timer_active(systemctl):
    return run([systemctl, "is-active", "--quiet", f"{ROLLBACK_UNIT}.timer"], check=False).returncode == 0


def require_root():
    if os.geteuid() != 0:
        raise PermissionError("This action requires root")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("render", "apply", "commit", "rollback", "status"))
    parser.add_argument("--ssh-port", type=int, default=22)
    parser.add_argument("--allow-local-port", type=int, action="append", default=[])
    parser.add_argument("--allow-system-dns", action="store_true")
    args = parser.parse_args()
    for port in [args.ssh_port, *args.allow_local_port]:
        if not 1 <= port <= 65535:
            parser.error("Ports must be in 1..65535")
    nft = shutil.which("nft")
    if args.action == "render":
        sys.stdout.write(rules(args.ssh_port, args.allow_local_port, args.allow_system_dns))
        return
    require_root()
    if not nft:
        raise RuntimeError("nft is required")
    systemctl = shutil.which("systemctl")
    if not systemctl:
        raise RuntimeError("systemctl is required")
    if args.action == "status":
        print(f"table_present={table_exists(nft)} rollback_timer_active={timer_active(systemctl)}")
        return
    if args.action == "rollback":
        run([systemctl, "stop", f"{ROLLBACK_UNIT}.timer"], check=False)
        if table_exists(nft):
            run([nft, "delete", "table", "inet", TABLE])
        print("Own table removed; rollback timer stopped")
        return
    if args.action == "commit":
        if not table_exists(nft) or not timer_active(systemctl):
            raise RuntimeError("Table and live rollback timer are both required to commit")
        run([systemctl, "stop", f"{ROLLBACK_UNIT}.timer"])
        if timer_active(systemctl) or not table_exists(nft):
            raise RuntimeError("Commit did not leave a live table with the timer stopped")
        print("Own rollback timer stopped; table remains installed")
        return
    if table_exists(nft) or timer_active(systemctl):
        raise RuntimeError("Own table or rollback timer already exists; inspect before applying")
    rule_text = rules(args.ssh_port, args.allow_local_port, args.allow_system_dns)
    run([nft, "-c", "-f", "-"], input_text=rule_text)
    systemd_run = shutil.which("systemd-run")
    if not systemd_run:
        raise RuntimeError("systemd-run is required")
    run([systemd_run, f"--unit={ROLLBACK_UNIT}", "--on-active=180s", "--collect",
         nft, "delete", "table", "inet", TABLE])
    if not timer_active(systemctl):
        raise RuntimeError("Rollback timer did not become active; rules were not applied")
    try:
        run([nft, "-f", "-"], input_text=rule_text)
    except Exception:
        if not table_exists(nft):
            run([systemctl, "stop", f"{ROLLBACK_UNIT}.timer"], check=False)
        raise
    print("Own OUTPUT table applied; automatic rollback is armed for 180 seconds")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, RuntimeError, subprocess.CalledProcessError) as exc:
        sys.exit(f"guest isolation: {exc}")
