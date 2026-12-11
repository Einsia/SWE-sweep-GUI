#!/usr/bin/env python3
"""Verify the staged app opens a real Xorg window as qa."""
from __future__ import annotations

import hashlib
import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import time

from PIL import Image


def windows() -> dict[str, dict[str, str]]:
    result = subprocess.run(["wmctrl", "-lp"], capture_output=True, text=True, check=True)
    found = {}
    for line in result.stdout.splitlines():
        parts = line.split(None, 4)
        if len(parts) == 5:
            found[parts[0]] = {"pid": parts[2], "title": parts[4]}
    # GTK pop-up menus are often absent from wmctrl's EWMH window list.
    visible = subprocess.run(["xdotool", "search", "--onlyvisible", "--name", "Diodon"],
                             capture_output=True, text=True)
    for window_id in visible.stdout.splitlines():
        pid = subprocess.run(["xdotool", "getwindowpid", window_id], capture_output=True, text=True)
        name = subprocess.run(["xdotool", "getwindowname", window_id], capture_output=True, text=True)
        if pid.returncode == 0:
            found.setdefault(window_id, {"pid": pid.stdout.strip(), "title": name.stdout.strip()})
    return found


def main() -> None:
    app, instance_id, entrypoint = sys.argv[1:]
    assert os.getuid() == 1001
    assert os.environ.get("DISPLAY") == ":0"
    assert Path("/sys/devices/virtual/dmi/id/board_asset_tag").read_text().strip() == instance_id
    assert Path(entrypoint).is_file() and os.access(entrypoint, os.X_OK)
    assert Path("/opt/swe-gui/manuals", app, "README.md").is_file()
    assert Path("/opt/swe-gui/provenance", app + ".json").is_file()
    for name in ("system.md", "user.txt", "report_template.html"):
        assert Path("/opt/swe-gui/task", name).is_file()
    assert not Path("/home/qa/output/qa_report.html").exists()

    output = Path("/home/qa/output/infra_smoke")
    output.mkdir(mode=0o700, exist_ok=True)
    before = windows()
    log = (output / "application.log").open("wb")
    process = subprocess.Popen([entrypoint], stdout=log, stderr=subprocess.STDOUT,
                               start_new_session=True, cwd="/home/qa/work")
    new_windows: dict[str, dict[str, str]] = {}
    try:
        # Diodon starts as a resident clipboard service; a second invocation
        # asks that service to show its history menu.
        time.sleep(4)
        if process.poll() is not None:
            raise RuntimeError(f"Diodon service exited before menu request: {process.returncode}")
        request = subprocess.run([entrypoint], stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                 timeout=20, cwd="/home/qa/work")
        if request.returncode != 0:
            raise RuntimeError(f"Diodon menu request failed: {request.returncode}")
        deadline = time.monotonic() + 120
        while time.monotonic() < deadline:
            current = windows()
            visible_by_pid = subprocess.run(
                ["xdotool", "search", "--onlyvisible", "--pid", str(process.pid)],
                capture_output=True, text=True)
            for window_id in visible_by_pid.stdout.splitlines():
                name = subprocess.run(["xdotool", "getwindowname", window_id],
                                      capture_output=True, text=True)
                current.setdefault(window_id, {"pid": str(process.pid), "title": name.stdout.strip()})
            new_windows = {}
            for key, value in current.items():
                if key in before:
                    continue
                try:
                    if os.getpgid(int(value["pid"])) == process.pid:
                        new_windows[key] = value
                except (ValueError, ProcessLookupError, PermissionError):
                    continue
            if new_windows:
                break
            if process.poll() is not None:
                break
            time.sleep(2)
        if not new_windows:
            raise RuntimeError(f"No new visible GUI window; process exit={process.poll()}")
        time.sleep(3)
        if process.poll() is not None:
            raise RuntimeError(f"App exited before screenshot: {process.returncode}")
        screenshot = output / "application.png"
        subprocess.run(["scrot", str(screenshot)], check=True, timeout=20)
        with Image.open(screenshot) as image:
            width, height = image.size
            extrema = image.convert("RGB").getextrema()
        if width < 1024 or height < 768 or not any(high > low for low, high in extrema):
            raise RuntimeError("Desktop screenshot has invalid size or blank pixels")
        receipt = {
            "app": app, "instance_id": instance_id, "entrypoint": entrypoint,
            "window_ids": new_windows, "screenshot": str(screenshot),
            "screenshot_sha256": hashlib.sha256(screenshot.read_bytes()).hexdigest(),
            "width": width, "height": height, "nonblank": True,
            "process_pid": process.pid, "process_alive_at_capture": True,
            "model_attempt": False,
        }
        (output / "receipt.json").write_text(json.dumps(receipt, indent=2) + "\n")
        print(json.dumps(receipt))
    finally:
        if process.poll() is None:
            os.killpg(process.pid, signal.SIGTERM)
            try:
                process.wait(timeout=15)
            except subprocess.TimeoutExpired:
                os.killpg(process.pid, signal.SIGKILL)
                process.wait(timeout=10)
        log.close()


if __name__ == "__main__":
    main()
