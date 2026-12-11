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

MAIN_WINDOW_TITLE = "Luminance HDR 2.6.1_GIT-e1c7cc"
DONATION_WINDOW_TITLE = "Luminance HDR - Make a Donation"


def windows() -> dict[str, dict[str, str]]:
    result = subprocess.run(["wmctrl", "-lp"], capture_output=True, text=True, check=True)
    found = {}
    for line in result.stdout.splitlines():
        parts = line.split(None, 4)
        if len(parts) == 5:
            found[parts[0]] = {"pid": parts[2], "title": parts[4]}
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
    dialog_actions: list[dict[str, str]] = []
    dismissed: dict[str, int] = {}

    def owned_windows(current: dict[str, dict[str, str]]) -> dict[str, dict[str, str]]:
        owned = {}
        for key, value in current.items():
            if key in before:
                continue
            try:
                if os.getpgid(int(value["pid"])) == process.pid:
                    owned[key] = value
            except (ValueError, ProcessLookupError, PermissionError):
                continue
        return owned

    def capture_owned(owned: dict[str, dict[str, str]], label: str) -> None:
        (output / (label + "-windows.json")).write_text(json.dumps(owned, indent=2) + "\n")
        for key in owned:
            subprocess.run(["import", "-window", key, str(output / (label + "-" + key + ".png"))],
                           capture_output=True, timeout=10, check=False)

    try:
        deadline = time.monotonic() + 120
        while time.monotonic() < deadline:
            current = windows()
            owned = owned_windows(current)
            notices = {key: value for key, value in owned.items()
                       if value["title"] == DONATION_WINDOW_TITLE}
            for key, value in notices.items():
                count = dismissed.get(key, 0)
                if count >= 2:
                    continue
                capture_owned({key: value}, f"donation-{count}")
                # The fixed build opens this modal before showing its main editor.
                # Use the normal close paths only on this launch's exact dialog.
                subprocess.run(["xdotool", "windowactivate", "--sync", key],
                               capture_output=True, timeout=5, check=True)
                action = "Escape" if count == 0 else "alt+F4"
                subprocess.run(["xdotool", "key", "--clearmodifiers", action],
                               capture_output=True, timeout=5, check=True)
                dismissed[key] = count + 1
                dialog_actions.append({"window_id": key, "pid": value["pid"], "key": action})
            new_windows = {key: value for key, value in owned.items()
                           if value["title"].startswith(MAIN_WINDOW_TITLE)}
            if new_windows and not notices:
                break
            if process.poll() is not None:
                break
            time.sleep(2)
        remaining = owned_windows(windows())
        if not new_windows or any(value["title"] == DONATION_WINDOW_TITLE for value in remaining.values()):
            capture_owned(remaining, "failure")
            raise RuntimeError(f"No unblocked main GUI window; process exit={process.poll()}")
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
            "startup_dialog_actions": dialog_actions,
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
