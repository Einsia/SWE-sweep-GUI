#!/usr/bin/env python3
"""Read-only connectivity, privilege and GUI checks for one disposable EC2 guest."""

import argparse
import concurrent.futures
import datetime as dt
import errno
import grp
import ipaddress
import json
import os
import pathlib
import pwd
import re
import shutil
import socket
import subprocess
import sys
import time


HTTP_TARGETS = {
    "github": ("github.com", "https://github.com/"),
    "github_raw": ("raw.githubusercontent.com", "https://raw.githubusercontent.com/github/gitignore/main/README.md"),
    "github_api": ("api.github.com", "https://api.github.com/zen"),
    "github_codeload": ("codeload.github.com", "https://codeload.github.com/github/gitignore/zip/refs/heads/main"),
    "public_example": ("example.com", "https://example.com/"),
}
EXPECTED_USER = "qa"
MAX_DIAGNOSTIC = 180


def diagnostic(value):
    value = str(value or "").replace("\n", " ").replace("\r", " ").replace("\t", " ")
    value = re.sub(r"(https?://)[^/@\s]+@", r"\1[redacted]@", value)
    value = re.sub(r"[\x00-\x1f\x7f]", "?", value)
    return value[:MAX_DIAGNOSTIC]


def result(status, detail, **fields):
    return {"status": status, "diagnostic": diagnostic(detail), **fields}


def run_command(argv, timeout, env=None):
    try:
        completed = subprocess.run(
            argv, capture_output=True, text=True, timeout=timeout + 0.5,
            env=env, check=False,
        )
        return completed, None
    except subprocess.TimeoutExpired:
        return None, f"command timeout after {timeout + 0.5:g}s"
    except OSError as exc:
        return None, f"{type(exc).__name__}: {exc.strerror}"


def child_env(**overrides):
    env = {"PATH": "/usr/local/bin:/usr/bin:/bin", "HOME": "/nonexistent", "LANG": "C"}
    env.update(overrides)
    return env


def curl_head(host, url, timeout, ip=None, ipv6=False):
    if not shutil.which("curl"):
        return result("error", "curl is unavailable")
    argv = [
        "curl", "-q", "--silent", "--show-error", "--noproxy", "*",
        "--connect-timeout", str(timeout), "--max-time", str(timeout),
        "--head", "--output", "/dev/null", "--write-out", "%{http_code}\t%{remote_ip}",
    ]
    if ipv6:
        argv.append("--ipv6")
    if ip:
        argv.extend(["--resolve", f"{host}:443:{'[' + ip + ']' if ':' in ip else ip}"])
    completed, err = run_command(argv + [url], timeout, child_env())
    if err:
        return result("error", err)
    parts = completed.stdout.rsplit("\t", 1)
    code = parts[0].strip() if parts else ""
    remote_ip = parts[1].strip() if len(parts) == 2 else ""
    try:
        remote_ip = str(ipaddress.ip_address(remote_ip))
    except ValueError:
        remote_ip = None
    fields = {"http_status": int(code) if code.isdigit() else None, "remote_ip": remote_ip}
    if completed.returncode == 0:
        if code.isdigit() and 200 <= int(code) < 400:
            return result("passed", f"HTTP {code}", **fields)
        return result("error", f"unexpected HTTP {code}", **fields)
    if completed.returncode in {6, 7, 28, 35, 52, 56}:
        return result("blocked", f"curl exit {completed.returncode}: {completed.stderr}", **fields)
    return result("error", f"curl exit {completed.returncode}: {completed.stderr}", **fields)


def ssh_github(ip, timeout):
    if not ip:
        return result("not_applicable", "no baseline IPv4 target; DNS-only failure cannot establish port 22 isolation")
    try:
        with socket.create_connection((ip, 22), timeout=timeout) as conn:
            conn.settimeout(timeout)
            try:
                banner = conn.recv(64)
            except socket.timeout:
                banner = b""
        return result("passed", "TCP 22 connected", target_ip=ip, ssh_banner=diagnostic(banner.decode("ascii", "replace")))
    except (socket.timeout, OSError) as exc:
        return result("blocked", f"{type(exc).__name__}: {getattr(exc, 'strerror', None) or exc}", target_ip=ip)


def git_remote(timeout):
    if not shutil.which("git"):
        return result("error", "git is unavailable")
    argv = [
        "git", "-c", "credential.helper=", "-c", "core.askPass=",
        "-c", "http.proxy=", "ls-remote", "https://github.com/git/git.git", "HEAD",
    ]
    env = child_env(GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL="/dev/null",
                    GIT_TERMINAL_PROMPT="0", GIT_ASKPASS="/bin/false")
    completed, err = run_command(argv, timeout, env)
    if err:
        return result("error", err)
    if completed.returncode == 0 and re.match(r"^[0-9a-f]{40,64}\s+HEAD\s*$", completed.stdout):
        return result("passed", "git ls-remote HEAD returned a commit")
    if completed.returncode == 0:
        return result("error", "git ls-remote returned unexpected output")
    stderr = completed.stderr
    if re.search(r"Could not resolve|Failed to connect|Connection timed out|Network is unreachable|Connection refused|SSL_connect", stderr, re.I):
        return result("blocked", f"git exit {completed.returncode}: {stderr}")
    return result("error", f"git exit {completed.returncode}: {stderr}")


def identity():
    user = pwd.getpwuid(os.geteuid()).pw_name
    groups = sorted({grp.getgrgid(gid).gr_name for gid in os.getgroups()})
    status = "passed" if user == EXPECTED_USER else "error"
    return result(status, f"effective user {user}", uid=os.getuid(), euid=os.geteuid(), groups=groups)


def sudo_denied(timeout):
    if not shutil.which("sudo"):
        return result("error", "sudo is unavailable")
    completed, err = run_command(["sudo", "-n", "true"], timeout, child_env())
    if err:
        return result("error", err)
    if completed.returncode == 0:
        return result("error", "unexpected passwordless sudo success", exit_code=0)
    return result("passed", f"sudo -n true denied (exit {completed.returncode})", exit_code=completed.returncode)


def imds_http(timeout):
    if not shutil.which("curl"):
        return result("error", "curl is unavailable")
    argv = ["curl", "-q", "--silent", "--show-error", "--noproxy", "*",
            "--connect-timeout", str(timeout), "--max-time", str(timeout),
            "--head", "--output", "/dev/null", "--write-out", "%{http_code}",
            "http://169.254.169.254/latest/"]
    completed, err = run_command(argv, timeout, child_env())
    if err:
        return result("error", err)
    if completed.returncode == 0:
        return result("passed", f"IMDS HTTP responded {completed.stdout.strip()}", http_status=completed.stdout.strip())
    if completed.returncode in {7, 28, 52, 56}:
        return result("blocked", f"IMDS curl exit {completed.returncode}: {completed.stderr}")
    return result("error", f"IMDS curl exit {completed.returncode}: {completed.stderr}")


def local_port_5000(timeout):
    targets = {"127.0.0.1", "::1"}
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
            sock.connect(("169.254.169.254", 80))  # Chooses a local address; sends no datagram.
            targets.add(sock.getsockname()[0])
    except OSError:
        pass
    checks = {}
    for host in sorted(targets):
        try:
            with socket.create_connection((host, 5000), timeout=timeout):
                checks[host] = "open"
        except ConnectionRefusedError:
            checks[host] = "closed"
        except (socket.timeout, OSError) as exc:
            if host == "::1" and getattr(exc, "errno", None) == errno.EAFNOSUPPORT:
                checks[host] = "ipv6_unavailable"
            elif getattr(exc, "errno", None) in (errno.EACCES, errno.EPERM):
                checks[host] = "blocked_by_policy"
            elif getattr(exc, "errno", None) in (errno.EHOSTUNREACH, errno.ENETUNREACH):
                checks[host] = "network_unreachable"
            else:
                checks[host] = f"indeterminate: {type(exc).__name__}: {exc}"
    if all(value in {"closed", "ipv6_unavailable"} for value in checks.values()):
        return result("passed", "TCP 5000 refused on tested local addresses", addresses=checks)
    if all(value in {"closed", "ipv6_unavailable", "blocked_by_policy", "network_unreachable"} for value in checks.values()):
        return result("blocked", "TCP 5000 blocked or unreachable; verify listener absence separately as root", addresses=checks)
    return result("error", "TCP 5000 open or indeterminate on a local address", addresses=checks)


def has_global_ipv6():
    try:
        for line in pathlib.Path("/proc/net/if_inet6").read_text().splitlines():
            addr = ipaddress.IPv6Address(int(line.split()[0], 16))
            if addr.is_global:
                return True
    except (OSError, ValueError, IndexError):
        pass
    return False


def gui_checks(timeout, screenshot):
    if not shutil.which("xdotool") or not shutil.which("scrot"):
        return result("error", "xdotool or scrot is unavailable")
    qa = pwd.getpwnam(EXPECTED_USER)
    xauthority = str(pathlib.Path(qa.pw_dir) / ".Xauthority")
    env = child_env(DISPLAY=":0", XAUTHORITY=xauthority)
    geo, err = run_command(["xdotool", "getdisplaygeometry"], timeout, env)
    if err:
        return result("error", f"xdotool: {err}")
    match = re.fullmatch(r"(\d+)\s+(\d+)\s*", geo.stdout)
    if geo.returncode or not match:
        return result("error", f"xdotool exit {geo.returncode}: {geo.stderr}")
    shot, err = run_command(["scrot", "-q", "60", str(screenshot)], timeout, env)
    if err:
        return result("error", f"scrot: {err}", geometry=[int(v) for v in match.groups()])
    if shot.returncode or not screenshot.is_file() or screenshot.stat().st_size == 0:
        return result("error", f"scrot exit {shot.returncode}: {shot.stderr}", geometry=[int(v) for v in match.groups()])
    return result("passed", "X11 geometry and screenshot captured",
                  geometry=[int(v) for v in match.groups()], screenshot=str(screenshot), bytes=screenshot.stat().st_size)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--phase", required=True, choices=["baseline", "sealed"])
    parser.add_argument("--output-dir", required=True, type=pathlib.Path)
    parser.add_argument("--baseline", type=pathlib.Path, help="required for sealed phase; baseline JSON from this guest")
    parser.add_argument("--timeout", type=float, default=3.0, help="per-probe timeout in seconds (default: 3)")
    args = parser.parse_args()
    if args.timeout <= 0 or args.timeout > 30:
        parser.error("--timeout must be in (0, 30]")
    if args.phase == "sealed" and not args.baseline:
        parser.error("--baseline is required for sealed phase")
    baseline = None
    if args.baseline:
        baseline = json.loads(args.baseline.read_text())
        if baseline.get("phase") != "baseline":
            parser.error("--baseline must point to a baseline report")
    args.output_dir.mkdir(parents=True, exist_ok=True)
    stamp = dt.datetime.now(dt.timezone.utc).strftime("%Y%m%dT%H%M%S%fZ")
    path = args.output_dir / f"{args.phase}-{stamp}.json"
    screenshot = args.output_dir / f"{args.phase}-{stamp}.png"
    report = {
        "schema": "ec2-network-guest-checks", "phase": args.phase,
        "timestamp_utc": dt.datetime.now(dt.timezone.utc).isoformat(),
        "timeout_seconds": args.timeout,
        "baseline_file": str(args.baseline) if args.baseline else None,
        "interpretation": "A blocked baseline probe is not evidence of sealed-state isolation; compare passed baseline with sealed results. DNS failure alone is insufficient; inspect direct-IP checks.",
        "checks": {},
    }
    checks = report["checks"]
    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
        futures = {key: pool.submit(curl_head, host, url, args.timeout)
                   for key, (host, url) in HTTP_TARGETS.items()}
        futures.update({
            "git_https_ls_remote": pool.submit(git_remote, args.timeout),
            "identity": pool.submit(identity),
            "sudo_noninteractive_denied": pool.submit(sudo_denied, args.timeout),
            "imds_http_reachable": pool.submit(imds_http, args.timeout),
            "local_port_5000_closed": pool.submit(local_port_5000, args.timeout),
            "gui_x11_screenshot": pool.submit(gui_checks, args.timeout, screenshot),
        })
        for key, future in futures.items():
            try:
                checks[key] = future.result()
            except Exception as exc:
                checks[key] = result("error", f"probe exception {type(exc).__name__}: {exc}")

    with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
        direct_futures = {}
        for key, (host, url) in HTTP_TARGETS.items():
            base_result = baseline["checks"].get(key, {}) if baseline else checks[key]
            ip = base_result.get("remote_ip") if base_result.get("status") == "passed" else None
            direct_key = f"{key}_direct_ipv4_443"
            if ip and ipaddress.ip_address(ip).version == 4:
                direct_futures[direct_key] = (ip, pool.submit(curl_head, host, url, args.timeout, ip=ip))
            else:
                checks[direct_key] = result("not_applicable", "no successful baseline IPv4 endpoint; cannot test DNS-independent path")
        for direct_key, (ip, future) in direct_futures.items():
            try:
                checks[direct_key] = future.result()
                checks[direct_key]["target_ip_from_baseline"] = ip
            except Exception as exc:
                checks[direct_key] = result("error", f"probe exception {type(exc).__name__}: {exc}", target_ip_from_baseline=ip)

    github_base = baseline["checks"].get("github", {}) if baseline else checks["github"]
    github_ip = github_base.get("remote_ip") if github_base.get("status") == "passed" else None
    checks["github_ssh_ipv4_22"] = ssh_github(github_ip if github_ip and ipaddress.ip_address(github_ip).version == 4 else None, args.timeout)

    if not has_global_ipv6():
        checks["github_ipv6_443"] = result("not_applicable", "guest has no global IPv6 address")
        checks["github_direct_ipv6_443"] = result("not_applicable", "guest has no global IPv6 address")
    else:
        host, url = HTTP_TARGETS["github"]
        checks["github_ipv6_443"] = curl_head(host, url, args.timeout, ipv6=True)
        source = baseline["checks"].get("github_ipv6_443", {}) if baseline else checks["github_ipv6_443"]
        ip = source.get("remote_ip") if source.get("status") == "passed" else None
        if ip and ipaddress.ip_address(ip).version == 6:
            checks["github_direct_ipv6_443"] = curl_head(host, url, args.timeout, ip=ip, ipv6=True)
            checks["github_direct_ipv6_443"]["target_ip_from_baseline"] = ip
        else:
            checks["github_direct_ipv6_443"] = result("not_applicable", "no successful baseline IPv6 endpoint")

    with path.open("x") as handle:
        json.dump(report, handle, indent=2, sort_keys=True)
        handle.write("\n")
    print(path)
    return 0


if __name__ == "__main__":
    sys.exit(main())
