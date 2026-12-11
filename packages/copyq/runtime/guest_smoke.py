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
    return found


def open_copyq(entrypoint: str, process: subprocess.Popen) -> None:
    deadline = time.monotonic() + 45
    last_error = "server not ready"
    while time.monotonic() < deadline and process.poll() is None:
        try:
            result = subprocess.run(
                [entrypoint, "add", "--", "SWESweepGUI ordinary clipboard sample"],
                capture_output=True, text=True, timeout=5,
            )
        except subprocess.TimeoutExpired:
            last_error = "add command timed out"
        else:
            if result.returncode == 0:
                shown = subprocess.run([entrypoint, "show"], capture_output=True, text=True, timeout=5)
                if shown.returncode == 0:
                    return
                last_error = f"show failed: {shown.stderr.strip()}"
            else:
                last_error = f"add failed: {result.stderr.strip()}"
        time.sleep(1)
    raise RuntimeError(f"CopyQ smoke could not show a sample item: {last_error}; server exit={process.poll()}")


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
        if app == "copyq":
            open_copyq(entrypoint, process)
        deadline = time.monotonic() + 120
        while time.monotonic() < deadline:
            current = windows()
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
