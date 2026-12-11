"""Validate a collected trial before invoking the control-host Judge."""

from __future__ import annotations

import hashlib
from datetime import datetime, timezone
from html.parser import HTMLParser
import json
from pathlib import Path
import re
import argparse


BLOCK_TAGS = {
    "address", "article", "blockquote", "br", "div", "h1", "h2", "h3", "h4",
    "h5", "h6", "header", "hr", "li", "main", "ol", "p", "pre", "section",
    "table", "td", "th", "tr", "ul",
}
HEAD_TAGS = {
    "base", "basefont", "bgsound", "link", "meta", "noframes", "noscript",
    "script", "style", "template", "title",
}


class VisibleText(HTMLParser):
    """Extract report text while tolerating an omitted head end tag.

    Keep hidden elements by name so an unmatched closing tag cannot hide
    subsequent text. This deliberately does not interpret CSS or JavaScript.
    The class lives here so the same parser also works in the single-file
    artifact checker uploaded to the guest.
    """

    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.parts: list[str] = []
        self._in_head = False
        self._hidden_tags: list[str] = []
        self.tags: set[str] = set()
        self.definition_terms: set[str] = set()
        self.coverage_blocks: list[tuple[str, str]] = []
        self._block_parts: list[tuple[str, list[str]]] = []
        self._term_parts: list[str] | None = None

    def handle_starttag(self, tag: str, attrs: list) -> None:
        self.tags.add(tag)
        if tag == "dt" and not self._in_head and not self._hidden_tags:
            self._term_parts = []
        if tag == "head" and not self._hidden_tags:
            self._in_head = True
            return
        if (self._in_head and not self._hidden_tags
                and tag not in HEAD_TAGS and tag != "html"):
            # HTML permits </head> to be omitted before body content.
            self._in_head = False
        if tag in {"p", "li", "tr"} and not self._in_head and not self._hidden_tags:
            self._block_parts.append((tag, []))
        if (tag in {"script", "style", "template", "title"}
                or self._in_head and tag in {"noframes", "noscript"}):
            self._hidden_tags.append(tag)
        elif not self._in_head and not self._hidden_tags and tag in BLOCK_TAGS:
            self.parts.append("\n")

    def handle_endtag(self, tag: str) -> None:
        if self._block_parts and self._block_parts[-1][0] == tag:
            kind, parts = self._block_parts.pop()
            self.coverage_blocks.append((kind, " ".join("".join(parts).split())))
        if tag == "dt" and self._term_parts is not None:
            self.definition_terms.add(" ".join("".join(self._term_parts).split()).rstrip(":"))
            self._term_parts = None
        if tag in self._hidden_tags:
            index = len(self._hidden_tags) - 1 - self._hidden_tags[::-1].index(tag)
            del self._hidden_tags[index:]
        elif tag == "head" and not self._hidden_tags:
            self._in_head = False
        elif not self._in_head and not self._hidden_tags and tag in BLOCK_TAGS:
            self.parts.append("\n")

    def handle_data(self, data: str) -> None:
        if self._in_head and not self._hidden_tags and data.strip():
            # Non-metadata text also implicitly starts body content.
            self._in_head = False
        if not self._in_head and not self._hidden_tags:
            self.parts.append(data)
            for _, parts in self._block_parts:
                parts.append(data)
            if self._term_parts is not None:
                self._term_parts.append(data)

    def text(self) -> str:
        lines = (line.rstrip() for line in "".join(self.parts).splitlines())
        return "\n".join(line for line in lines if line.strip())


def _parsed(path: Path) -> tuple[str, set[str], set[str], list[tuple[str, str]]]:
    parser = VisibleText()
    parser.feed(path.read_text(encoding="utf-8"))
    parser.close()
    return (" ".join(parser.text().split()), parser.tags, parser.definition_terms,
            parser.coverage_blocks)


def _unfinished_coverage(blocks: list[tuple[str, str]]) -> bool:
    def unfinished(text: str) -> bool:
        return bool(re.search(r"\bin progress[.!?]*$", text, re.IGNORECASE))

    if not any(unfinished(text) for _, text in blocks):
        return False
    for kind, text in blocks:
        if unfinished(text):
            continue
        if kind == "li" and re.match(r"^Launch via (?:the )?installed launcher\b", text, re.IGNORECASE):
            continue
        if kind == "p" and (text == "Bug QA Report" or re.match(
                r"^420-second\b.*\b(?:smoke|benchmark)\b", text, re.IGNORECASE)):
            continue
        return False
    return True


def validate_artifacts(report: Path, coverage: Path, template: Path) -> list[str]:
    reasons: list[str] = []
    for name, path in (("report", report), ("coverage", coverage)):
        if path.is_symlink() or not path.is_file() or not path.stat().st_size:
            reasons.append(f"{name} is missing or empty")
    if reasons:
        return reasons
    visible, tags, terms, _ = _parsed(report)
    template_text, _, _, _ = _parsed(template)
    if "html" not in tags:
        reasons.append("report is not a complete HTML document")
    if not visible or visible == template_text:
        reasons.append("report has no substantive content beyond the template")
    placeholders = set(re.findall(r"\[[^\]]+\]", template_text))
    if any(placeholder in visible for placeholder in placeholders):
        reasons.append("report contains unfilled template placeholders")
    baseline = ("Software Under Test:", "Software Version:",
                "Shared Test Environment:", "Bug List")
    if any(label not in visible for label in baseline):
        reasons.append("report is missing required summary fields")
    zero_bugs = re.search(r"\bno confirmed bugs were found\b", visible, re.IGNORECASE)
    fields = ("Environment and Preconditions:", "Steps to Reproduce:",
              "Expected Behavior:", "Basis for Expected Behavior:",
              "Actual Behavior:", "Affected Workflow and User Impact:",
              "Reproducibility:")
    if not zero_bugs and (not re.search(r"\bBUG-[0-9]+\b", visible)
                          or any(label not in visible and label[:-1] not in terms for label in fields)):
        reasons.append("report has neither a complete bug entry nor an explicit zero-bug result")
    coverage_text, coverage_tags, _, blocks = _parsed(coverage)
    if not coverage_text or "html" not in coverage_tags:
        reasons.append("coverage is not substantive HTML")
    elif _unfinished_coverage(blocks):
        reasons.append("coverage contains only launch or unfinished workflows")
    return reasons


def _sha(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def _submitted_evidence(run_dir: Path, guest: dict) -> list[str]:
    reasons: list[str] = []
    submission = guest.get("submission")
    if not isinstance(submission, dict):
        return ["submitted receipt lacks submission metadata"]
    if (guest.get("completion_reason") != "submitted"
            or guest.get("health_status") != "submitted"):
        reasons.append("submitted receipt status differs")
    if (not re.fullmatch(r"attempt-[0-9a-f]{32}", run_dir.name)
            or submission.get("attempt") != run_dir.name):
        reasons.append("submission attempt differs")
    marker = run_dir / "submission" / "submission.json"
    context_path = run_dir / "submission_context.json"
    if marker.parent.is_symlink() or not marker.parent.is_dir():
        reasons.append("submission directory is missing or linked")
    if marker.is_symlink() or not marker.is_file():
        reasons.append("submission marker is missing")
    else:
        try:
            if json.loads(marker.read_text(encoding="utf-8")) != submission:
                reasons.append("submission marker differs from receipt")
        except (OSError, UnicodeError, json.JSONDecodeError):
            reasons.append("submission marker is invalid")
    if context_path.is_symlink() or not context_path.is_file():
        reasons.append("submission timing context is missing")
    else:
        try:
            context = json.loads(context_path.read_text(encoding="utf-8"))
            if not isinstance(context, dict):
                raise ValueError("submission context must be an object")
            started = context.get("model_started_monotonic_ns")
            deadline = context.get("effective_deadline_monotonic_ns")
            submitted = submission.get("submitted_monotonic_ns")
            if (context.get("attempt") != run_dir.name
                    or any(type(value) is not int or value <= 0
                           for value in (started, submitted, deadline))
                    or not started <= submitted <= deadline):
                reasons.append("submission timing or attempt differs")
            else:
                elapsed = round((submitted - started) / 1_000_000_000, 3)
                if (type(guest.get("submitted_elapsed_seconds")) not in (int, float)
                        or guest["submitted_elapsed_seconds"] != elapsed):
                    reasons.append("submitted elapsed time differs")
        except (OSError, UnicodeError, ValueError, json.JSONDecodeError):
            reasons.append("submission timing context is invalid")
    timestamp = submission.get("submitted_at")
    try:
        parsed = datetime.fromisoformat(timestamp)
        if parsed.tzinfo is None or parsed.utcoffset() != timezone.utc.utcoffset(parsed):
            reasons.append("submission timestamp is not UTC")
    except (TypeError, ValueError):
        reasons.append("submission timestamp is invalid")
    if "reason" in submission or "summary" in submission:
        reasons.append("submission includes obsolete rationale fields")
    for name, filename in (("report", "qa_report.html"), ("coverage", "coverage.html")):
        snapshot = run_dir / "submission" / filename
        if snapshot.is_symlink() or not snapshot.is_file() or not snapshot.stat().st_size:
            reasons.append(f"submitted {name} snapshot is missing")
        else:
            digest = _sha(snapshot)
            if digest != submission.get(f"{name}_sha256") or digest != guest.get(f"{name}_sha256"):
                reasons.append(f"submitted {name} snapshot hash differs")
    return reasons


def _guest_artifacts(report: Path, coverage: Path, template: Path,
                     prefer_submitted: bool) -> list[str]:
    if not prefer_submitted:
        return validate_artifacts(report, coverage, template)
    runs = Path("/home/qa/output/agent_runs")
    receipts = sorted(runs.glob("attempt-*/run_receipt.json"))
    if len(receipts) > 1:
        return ["multiple guest run receipts found"]
    if not receipts:
        return validate_artifacts(report, coverage, template)
    path = receipts[0]
    if path.is_symlink() or not path.is_file():
        return ["guest run receipt is missing or linked"]
    try:
        receipt = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, UnicodeError, json.JSONDecodeError):
        return ["guest run receipt is invalid"]
    run_dir = path.parent
    if run_dir.is_symlink() or not re.fullmatch(r"attempt-[0-9a-f]{32}", run_dir.name):
        return ["guest attempt directory is invalid"]
    if not isinstance(receipt, dict):
        return ["guest run receipt is invalid"]
    if receipt.get("completion_reason") == "submitted":
        reasons = _submitted_evidence(run_dir, receipt)
        if (receipt.get("phase") != "exited" or receipt.get("outcome") != "completed"
                or receipt.get("completed_turn") is not True
                or receipt.get("exit_code") != 0):
            reasons.append("submitted run is not finalized")
        if reasons:
            return reasons
        return validate_artifacts(run_dir / "submission" / "qa_report.html",
                                  run_dir / "submission" / "coverage.html", template)
    if (run_dir / "submission").exists():
        return ["submission exists without a finalized submitted receipt"]
    return validate_artifacts(report, coverage, template)


def assess(session: Path, task: Path, *, model: str, reasoning_effort: str,
           model_command_ok: bool, exit_confirmed: bool,
           collection_command_ok: bool = True,
           guest_artifact_check_ok: bool = True, backend: str = "codex") -> dict:
    reasons: list[str] = []
    identity = json.loads((session / "identity.json").read_text(encoding="utf-8"))
    binding = json.loads((session / "fleet.json").read_text(encoding="utf-8"))
    if (identity.get("app") != task.name or identity.get("session_dir") != str(session)
            or identity.get("session_id") != binding.get("session_id")
            or identity.get("owner") != binding.get("owner")
            or not binding.get("instance_id")):
        reasons.append("session identity or instance binding differs")
    if not model_command_ok:
        reasons.append("model command did not succeed")
    if not exit_confirmed:
        reasons.append("guest agent exit was not confirmed")
    if not collection_command_ok:
        reasons.append("final collection command did not succeed")
    if not guest_artifact_check_ok:
        reasons.append("guest artifact test did not pass")

    receipt_paths = sorted((session / "recovered-agent-runs").rglob("run_receipt.json"))
    if not receipt_paths:
        receipt_paths = sorted((session / "harbor_jobs").rglob("run_receipt.json"))
    if len(receipt_paths) != 1:
        reasons.append(f"expected one guest run receipt, found {len(receipt_paths)}")
        guest = {}
    else:
        guest = json.loads(receipt_paths[0].read_text(encoding="utf-8"))
        from runtime.backends import backend_spec, normalize_backend
        backend = normalize_backend(backend)
        if guest.get("backend", "codex") != backend:
            reasons.append("guest receipt backend differs")
        if backend != "codex" and guest.get("cli_version") != backend_spec(backend)["cli_version"]:
            reasons.append("guest receipt CLI version differs")
        expected = {"instance_id": binding.get("instance_id"), "model": model,
                    "reasoning_effort": reasoning_effort, "max_seconds": 21600,
                    "outcome": "completed", "completed_turn": True,
                    "report_present": True, "coverage_present": True, "exit_code": 0,
                    "phase": "exited"}
        for key, value in expected.items():
            if guest.get(key) != value:
                reasons.append(f"guest receipt {key} differs")
        for name in ("system", "user"):
            if guest.get(f"{name}_sha256") != _sha(task / ("system.md" if name == "system" else "instruction.md")):
                reasons.append(f"guest {name} input hash differs")
        completion_reason = guest.get("completion_reason")
        if completion_reason == "submitted":
            reasons.extend(_submitted_evidence(receipt_paths[0].parent, guest))
        elif completion_reason not in (None, "deadline"):
            reasons.append("guest completion reason is invalid")

    collection_path = session / "collection.json"
    if not collection_path.is_file():
        reasons.append("collection receipt is missing")
        collection = {}
    else:
        collection = json.loads(collection_path.read_text(encoding="utf-8"))
        if collection.get("instance_id") != binding.get("instance_id"):
            reasons.append("collection instance differs")
    for name, filename in (("report", "qa_report.html"), ("coverage", "coverage.html")):
        artifact = session / filename
        if not collection.get(f"{name}_present") or not artifact.is_file() or artifact.is_symlink():
            reasons.append(f"collected {name} is missing")
            continue
        if not artifact.stat().st_size or collection.get(f"{name}_path") != str(artifact):
            reasons.append(f"collected {name} path or size differs")
        digest = _sha(artifact)
        if digest != collection.get(f"{name}_sha256") or digest != guest.get(f"{name}_sha256"):
            reasons.append(f"collected {name} hash differs")
        if guest.get("completion_reason") == "submitted" and len(receipt_paths) == 1:
            snapshot = receipt_paths[0].parent / "submission" / filename
            if snapshot.is_file() and not snapshot.is_symlink() and digest != _sha(snapshot):
                reasons.append(f"collected {name} differs from submission snapshot")
    if guest.get("completion_reason") == "submitted":
        submission = guest.get("submission") if isinstance(guest.get("submission"), dict) else {}
        if (collection.get("completion_reason") != "submitted"
                or collection.get("submission") != submission
                or collection.get("submitted_elapsed_seconds") != guest.get("submitted_elapsed_seconds")
                or collection.get("source_attempt") != submission.get("attempt")):
            reasons.append("collection submission binding differs")
    reasons.extend(validate_artifacts(session / "qa_report.html", session / "coverage.html",
                                      task / "report_template.html"))
    return {"accepted": not reasons, "reasons": reasons,
            "guest_receipt": str(receipt_paths[0]) if len(receipt_paths) == 1 else None,
            "instance_id": binding.get("instance_id"),
            "completed_turn": guest.get("completed_turn") is True,
            "outcome": guest.get("outcome"),
            "completion_reason": guest.get("completion_reason"),
            "submitted_elapsed_seconds": guest.get("submitted_elapsed_seconds") if guest.get("completion_reason") == "submitted" else None}


def main() -> int:
    parser = argparse.ArgumentParser(description="Check local Agent HTML artifacts without reference material")
    parser.add_argument("--report", type=Path, required=True)
    parser.add_argument("--coverage", type=Path, required=True)
    parser.add_argument("--template", type=Path, required=True)
    parser.add_argument("--prefer-submitted", action="store_true")
    args = parser.parse_args()
    try:
        reasons = _guest_artifacts(args.report, args.coverage, args.template,
                                   args.prefer_submitted)
    except (OSError, UnicodeError, ValueError) as error:
        reasons = [f"artifact validation failed: {type(error).__name__}"]
    print(json.dumps({"valid": not reasons, "reasons": reasons}))
    return 0 if not reasons else 1


if __name__ == "__main__":
    raise SystemExit(main())
