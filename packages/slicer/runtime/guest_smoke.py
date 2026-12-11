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

def parse_windows(output: str) -> dict[str, dict]:
    found = {}
    for line in output.splitlines():
        parts = line.split(None, 8)
        if len(parts) == 9:
            try:
                geometry = [int(value) for value in parts[3:7]]
                pid = int(parts[2])
            except ValueError:
                continue
            found[parts[0]] = {"pid": pid, "title": parts[8], "geometry": geometry}
    return found


def windows() -> dict[str, dict]:
    result = subprocess.run(["wmctrl", "-lpG"], capture_output=True, text=True, check=True)
    return parse_windows(result.stdout)


def window_pixels_nonblank(image, geometry: list[int]) -> bool:
    x, y, width, height = geometry
    # Exclude window decorations so a painted title bar cannot pass a blank client.
    left, top = max(0, x + width // 10), max(0, y + height // 5)
    right, bottom = min(image.width, x + width * 9 // 10), min(image.height, y + height * 9 // 10)
    if right - left < 240 or bottom - top < 180:
        return False
    extrema = image.crop((left, top, right, bottom)).convert("RGB").getextrema()
    return any(high > low for low, high in extrema)


def main() -> None:
    from PIL import Image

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
    new_windows: dict[str, dict] = {}
    try:
        deadline = time.monotonic() + 120
        while time.monotonic() < deadline:
            current = windows()
            new_windows = {}
            for key, value in current.items():
                if key in before:
                    continue
                try:
                    if os.getpgid(value["pid"]) == process.pid:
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
            app_window_nonblank = any(
                window_pixels_nonblank(image, value["geometry"])
                for value in new_windows.values()
            )
        if width < 1024 or height < 768 or not app_window_nonblank:
            raise RuntimeError("Application window is too small, off-screen or blank")
        receipt = {
            "app": app, "instance_id": instance_id, "entrypoint": entrypoint,
            "window_ids": new_windows, "screenshot": str(screenshot),
            "screenshot_sha256": hashlib.sha256(screenshot.read_bytes()).hexdigest(),
            "width": width, "height": height, "nonblank": True,
            "app_window_nonblank": app_window_nonblank,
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
