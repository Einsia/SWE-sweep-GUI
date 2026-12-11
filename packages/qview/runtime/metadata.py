"""Validate the metadata shipped with a SWE-sweep-GUI task package."""

from pathlib import Path
import json
import re


def load_metadata(root: Path) -> dict:
    value = json.loads((root / "config/package.json").read_text(encoding="utf-8"))
    if not isinstance(value, dict):
        raise ValueError("invalid config/package.json metadata")
    counts = value.get("task_reference_counts")
    if (value.get("package") != "swe-sweep-gui" or not isinstance(counts, dict) or not counts
            or any(not re.fullmatch(r"[a-z][a-z0-9]*", app) or type(count) is not int or count <= 0
                   for app, count in counts.items())
            or value.get("scoring_policy") != "reference-coverage"):
        raise ValueError("invalid config/package.json metadata")
    return value


def task_manifest(metadata: dict, app: str) -> dict:
    return {
        "task_id": app,
        "reference_count": metadata["task_reference_counts"][app],
        "paths": {
            "reference_report": "reference/report.md",
            "agent_system": "system.md",
            "agent_instruction": "instruction.md",
            "agent_report_template": "report_template.html",
            "software": "software",
            "manuals": "software/manuals.tar.gz",
            "judge_prompt": "../../runtime/judge/prompt.md",
        },
        "evidence_included": False,
    }
