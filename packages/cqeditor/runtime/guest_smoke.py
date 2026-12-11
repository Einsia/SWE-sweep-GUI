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

def windows() -> dict[str, dict]:
    result = subprocess.run(["wmctrl", "-lpG"], capture_output=True, text=True, check=True)
    found = {}
    for line in result.stdout.splitlines():
        parts = line.split(None, 8)
        if len(parts) == 9:
            try:
                geometry = [int(value) for value in parts[3:7]]
            except ValueError:
                continue
            found[parts[0]] = {"pid": parts[2], "title": parts[8],
                               "geometry": geometry}
    return found


def visible_content_bounds(image, window_rows: dict[str, dict]) -> list[int] | None:
    screen_width, screen_height = image.size
    for row in window_rows.values():
        x, y, width, height = row["geometry"]
        left, top = max(0, x), max(0, y)
        right, bottom = min(screen_width, x + width), min(screen_height, y + height)
        if right - left < 640 or bottom - top < 480:
            continue
        inset_x = min(50, (right - left) // 12)
        inset_y = min(50, (bottom - top) // 12)
        bounds = [left + inset_x, top + inset_y,
                  right - inset_x, bottom - inset_y]
        extrema = image.crop(tuple(bounds)).convert("RGB").getextrema()
        if any(high - low > 12 for low, high in extrema):
            return bounds
    return None


def active_window_is(window_id: str) -> bool:
    result = subprocess.run(["xdotool", "getactivewindow"], capture_output=True,
                            text=True, check=True, timeout=10)
    return int(result.stdout.strip()) == int(window_id, 16)


def is_cqeditor_main_title(title: str) -> bool:
    return title == "CQ-editor" or title.startswith("CQ-Editor: ")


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
                    if os.getpgid(int(value["pid"])) == process.pid:
                        new_windows[key] = value
                except (ValueError, ProcessLookupError, PermissionError):
                    continue
            if any(is_cqeditor_main_title(row["title"])
                   and row["geometry"][2] >= 640 and row["geometry"][3] >= 480
                   for row in new_windows.values()):
                break
            if process.poll() is not None:
                break
            time.sleep(2)
        main_windows = {key: row for key, row in new_windows.items()
                        if is_cqeditor_main_title(row["title"])
                        and row["geometry"][2] >= 640 and row["geometry"][3] >= 480}
        if not main_windows:
            raise RuntimeError(f"No new CQ-editor main window; process exit={process.poll()}")
        main_id = max(main_windows, key=lambda key: main_windows[key]["geometry"][2]
                      * main_windows[key]["geometry"][3])
        subprocess.run(["xdotool", "windowactivate", "--sync", main_id],
                       check=True, timeout=15)
        time.sleep(3)
        if process.poll() is not None:
            raise RuntimeError(f"App exited before screenshot: {process.returncode}")
        if not active_window_is(main_id):
            raise RuntimeError("CQ-editor main window lost focus before screenshot")
        screenshot = output / "application.png"
        subprocess.run(["scrot", str(screenshot)], check=True, timeout=20)
        if not active_window_is(main_id):
            raise RuntimeError("CQ-editor main window lost focus during screenshot")
        with Image.open(screenshot) as image:
            width, height = image.size
            content_bounds = visible_content_bounds(image, {main_id: main_windows[main_id]})
        if width < 1024 or height < 768 or content_bounds is None:
            raise RuntimeError("CQ-editor window is offscreen, too small, or blank")
        receipt = {
            "app": app, "instance_id": instance_id, "entrypoint": entrypoint,
            "window_ids": main_windows, "active_window_id": main_id,
            "screenshot": str(screenshot),
            "screenshot_sha256": hashlib.sha256(screenshot.read_bytes()).hexdigest(),
            "width": width, "height": height, "nonblank": True,
            "window_content_bounds": content_bounds,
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
