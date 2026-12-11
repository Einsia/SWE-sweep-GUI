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

HELP_WARNING = "Password Safe: Error initializing help"
SAMPLE_PASSPHRASE = "SWESweepGUI-Example-Only-2026"
SAMPLE_WINDOW_TITLE = "Password Safe - swe-sweep-gui-sample.psafe3"

def windows() -> dict[str, dict[str, str]]:
    result = subprocess.run(["wmctrl", "-lp"], capture_output=True, text=True, check=True)
    found = {}
    for line in result.stdout.splitlines():
        parts = line.split(None, 4)
        if len(parts) == 5:
            found[parts[0]] = {"pid": parts[2], "title": parts[4]}
    return found


def is_main_window(title: str) -> bool:
    return title == SAMPLE_WINDOW_TITLE


def app_windows(current: dict[str, dict[str, str]], before: dict[str, dict[str, str]],
                process_pid: int) -> tuple[dict[str, dict[str, str]], dict[str, dict[str, str]],
                                            dict[str, dict[str, str]], list[str]]:
    main_windows = {}
    unlock_dialogs = {}
    help_warnings = {}
    other_errors = []
    for key, value in current.items():
        if key in before:
            continue
        try:
            if os.getpgid(int(value["pid"])) != process_pid:
                continue
        except (ValueError, ProcessLookupError, PermissionError):
            continue
        if value["title"] == HELP_WARNING:
            help_warnings[key] = value
        elif value["title"].startswith("Password Safe: Error"):
            other_errors.append(value["title"])
        elif value["title"] == "Master Password Entry":
            unlock_dialogs[key] = value
        elif is_main_window(value["title"]):
            main_windows[key] = value
    return main_windows, unlock_dialogs, help_warnings, other_errors


def unlock_sample(window_id: str) -> None:
    geometry = subprocess.run(["xdotool", "getwindowgeometry", "--shell", window_id],
                              capture_output=True, text=True, check=True, timeout=10)
    dimensions = dict(line.split("=", 1) for line in geometry.stdout.splitlines() if "=" in line)
    width, height = int(dimensions["WIDTH"]), int(dimensions["HEIGHT"])
    if width < 100 or height < 100:
        raise RuntimeError("Master-password dialog has invalid geometry")
    subprocess.run(["xdotool", "windowactivate", "--sync", window_id], check=True, timeout=10)
    subprocess.run(["xdotool", "mousemove", "--window", window_id,
                    str(width * 55 // 100), str(height * 68 // 100), "click", "1"],
                   check=True, timeout=10)
    subprocess.run(["xdotool", "type", "--clearmodifiers", "--delay", "25", SAMPLE_PASSPHRASE],
                   check=True, timeout=20)
    subprocess.run(["xdotool", "key", "--clearmodifiers", "Return"], check=True, timeout=10)


def dismiss_help_warning(window_id: str) -> None:
    geometry = subprocess.run(["xdotool", "getwindowgeometry", "--shell", window_id],
                              capture_output=True, text=True, check=True, timeout=10)
    dimensions = dict(line.split("=", 1) for line in geometry.stdout.splitlines() if "=" in line)
    width, height = int(dimensions["WIDTH"]), int(dimensions["HEIGHT"])
    if width < 100 or height < 100:
        raise RuntimeError("Help-warning dialog has invalid geometry")
    subprocess.run(["xdotool", "windowactivate", "--sync", window_id], check=True, timeout=10)
    subprocess.run(["xdotool", "mousemove", "--window", window_id,
                    str(width * 87 // 100), str(height * 86 // 100), "click", "1"],
                   check=True, timeout=10)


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
    new_windows: dict[str, dict[str, str]] = {}
    help_warning_id = None
    help_warning_attempts: dict[str, int] = {}
    unlock_dialog_id = None
    try:
        deadline = time.monotonic() + 120
        while time.monotonic() < deadline:
            new_windows, unlock_dialogs, help_warnings, other_errors = app_windows(
                windows(), before, process.pid)
            if other_errors:
                raise RuntimeError(f"Password Safe startup error: {other_errors}")
            if help_warnings:
                warning_id = next(iter(help_warnings))
                if help_warning_id is None:
                    help_warning_id = warning_id
                    subprocess.run(["scrot", str(output / "help-warning.png")],
                                   check=True, timeout=20)
                attempts = help_warning_attempts.get(warning_id, 0)
                if attempts >= 3:
                    raise RuntimeError("Password Safe help warning remained open after three dismissals")
                dismiss_help_warning(warning_id)
                help_warning_attempts[warning_id] = attempts + 1
                time.sleep(2)
                continue
            if unlock_dialogs and unlock_dialog_id is None:
                unlock_dialog_id = next(iter(unlock_dialogs))
                unlock_sample(unlock_dialog_id)
            if new_windows and unlock_dialog_id is not None and not unlock_dialogs:
                break
            if process.poll() is not None:
                break
            time.sleep(2)
        if not new_windows:
            raise RuntimeError(f"No unlocked Password Safe main window; process exit={process.poll()}")
        if unlock_dialog_id is None:
            raise RuntimeError("Sample safe did not present a master-password dialog")
        time.sleep(3)
        new_windows, unlock_dialogs, help_warnings, other_errors = app_windows(
            windows(), before, process.pid)
        if other_errors or help_warnings or unlock_dialogs or not new_windows:
            raise RuntimeError("Password Safe did not remain at an unlocked main window")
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
            "sample_unlocked": True,
            "help_warning_observed": help_warning_id is not None,
            "help_warning_screenshot": str(output / "help-warning.png") if help_warning_id else None,
            "model_attempt": False,
        }
        (output / "receipt.json").write_text(json.dumps(receipt, indent=2) + "\n")
        print(json.dumps(receipt))
    except Exception as exc:
        final_windows = subprocess.run(["wmctrl", "-lp"], capture_output=True, text=True)
        (output / "failure-windows.txt").write_text(final_windows.stdout + final_windows.stderr)
        screenshot = subprocess.run(["scrot", str(output / "failure.png")],
                                    capture_output=True, text=True, timeout=20)
        (output / "failure.json").write_text(json.dumps({
            "error": str(exc), "process_exit": process.poll(),
            "help_warning_attempts": help_warning_attempts,
            "unlock_dialog_id": unlock_dialog_id,
            "wmctrl_returncode": final_windows.returncode,
            "screenshot_returncode": screenshot.returncode,
            "screenshot_error": screenshot.stderr,
        }, indent=2) + "\n")
        raise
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
