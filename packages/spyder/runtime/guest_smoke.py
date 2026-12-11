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


def alive(pid: int) -> bool:
    try:
        return Path(f"/proc/{pid}/stat").read_text().split()[2] != "Z"
    except (FileNotFoundError, ProcessLookupError):
        return False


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
    pid_file = output / "launch.pid"
    pid_file.unlink(missing_ok=True)
    env = os.environ.copy()
    if app == "spyder":
        env["SWE_SWEEP_GUI_LAUNCH_PID_FILE"] = str(pid_file)
    process = subprocess.Popen([entrypoint], stdout=log, stderr=subprocess.STDOUT,
                               start_new_session=True, cwd="/home/qa/work", env=env)
    new_windows: dict[str, dict[str, str]] = {}
    child_pid = None
    try:
        deadline = time.monotonic() + 120
        while time.monotonic() < deadline:
            if app == "spyder" and pid_file.exists():
                child_pid = int(pid_file.read_text().strip())
            owner_pid = child_pid if app == "spyder" else process.pid
            current = windows()
            new_windows = {}
            for key, value in current.items():
                if key in before or owner_pid is None:
                    continue
                try:
                    if os.getpgid(int(value["pid"])) == owner_pid:
                        new_windows[key] = value
                except (ValueError, ProcessLookupError, PermissionError):
                    continue
            if any("Spyder (Python" in value["title"] for value in new_windows.values()):
                break
            if process.poll() is not None and (app != "spyder" or process.returncode != 0 or child_pid is None):
                break
            if child_pid is not None and not alive(child_pid):
                break
            time.sleep(2)
        if not any("Spyder (Python" in value["title"] for value in new_windows.values()):
            raise RuntimeError(f"Spyder main window did not finish loading; process exit={process.poll()}")
        time.sleep(5)
        if app == "spyder" and (process.poll() != 0 or child_pid is None or not alive(child_pid)):
            raise RuntimeError("Broker-launched Spyder exited before screenshot")
        if app != "spyder" and process.poll() is not None:
            raise RuntimeError(f"App exited before screenshot: {process.returncode}")
        screenshot = output / "application.png"
        subprocess.run(["scrot", str(screenshot)], check=True, timeout=20)
        with Image.open(screenshot) as image:
            width, height = image.size
            extrema = image.convert("RGB").getextrema()
            editor_pixel = image.convert("RGB").getpixel((300, 300))
        if width < 1024 or height < 768 or not any(high > low for low, high in extrema):
            raise RuntimeError("Desktop screenshot has invalid size or blank pixels")
        if not (editor_pixel[0] < 100 and editor_pixel[1] < 120 and editor_pixel[2] < 140):
            raise RuntimeError("Spyder editor area was not visible at capture")
        receipt = {
            "app": app, "instance_id": instance_id, "entrypoint": entrypoint,
            "window_ids": new_windows, "screenshot": str(screenshot),
            "screenshot_sha256": hashlib.sha256(screenshot.read_bytes()).hexdigest(),
            "width": width, "height": height, "nonblank": True,
            "editor_pixel": editor_pixel,
            "process_pid": child_pid if app == "spyder" else process.pid,
            "launcher_pid": process.pid, "process_alive_at_capture": True,
            "model_attempt": False,
        }
        (output / "receipt.json").write_text(json.dumps(receipt, indent=2) + "\n")
        print(json.dumps(receipt))
    finally:
        if child_pid is not None and alive(child_pid):
            os.killpg(child_pid, signal.SIGTERM)
            deadline = time.monotonic() + 15
            while alive(child_pid) and time.monotonic() < deadline:
                time.sleep(0.2)
            if alive(child_pid):
                os.killpg(child_pid, signal.SIGKILL)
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
