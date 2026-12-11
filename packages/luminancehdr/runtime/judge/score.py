#!/usr/bin/env python3
"""Prepare a SWESweepGUI Judge request and score JSON decisions or legacy K/G answers."""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile


ROOT = Path(__file__).resolve().parents[2]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))
from runtime.acceptance import VisibleText

PROMPT = Path(__file__).with_name("prompt.md")
BUG_HEADING = re.compile(r"^### (BUG-[0-9]+):", re.MULTILINE)
FINAL_ANSWER = re.compile(r"([0-9]+)[ \t]*/[ \t]*([0-9]+)")
PLACEHOLDER = re.compile(r"\{(?:reference_list|agent_report_list)\}")


def atomic_text(path: Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile("w", encoding="utf-8", dir=path.parent, delete=False) as stream:
        name = stream.name
        stream.write(content)
    os.replace(name, path)


def atomic_json(path: Path, content: dict[str, object]) -> None:
    atomic_text(path, json.dumps(content, indent=2, sort_keys=True) + "\n")


def ensure_output_outside_task(task: Path, output: Path) -> None:
    resolved = output.resolve()
    if resolved.is_relative_to(ROOT.resolve()):
        raise ValueError("evaluation output must be outside the package directory")
    if resolved.is_relative_to(task.resolve()):
        raise ValueError("evaluation output must be outside the task directory")


def task_reference(task: Path) -> tuple[str, int]:
    manifest = json.loads((task / "manifest.json").read_text(encoding="utf-8"))
    count = manifest["reference_count"]
    if type(count) is not int or count <= 0:
        raise ValueError("manifest reference_count must be a positive integer")
    relative = Path(manifest["paths"]["reference_report"])
    if relative.is_absolute() or ".." in relative.parts:
        raise ValueError("reference_report must be a path inside the task")
    report_path = (task / relative).resolve()
    if not report_path.is_relative_to(task.resolve()):
        raise ValueError("reference_report resolves outside the task")
    report = report_path.read_text(encoding="utf-8")
    headings = BUG_HEADING.findall(report)
    if len(headings) != count or len(set(headings)) != count:
        raise ValueError(f"reference report has {len(headings)} unique BUG entries; manifest expects {count}")
    return report, count


def prepare(task: Path, report_path: Path, output: Path) -> None:
    ensure_output_outside_task(task, output)
    if output.resolve() == report_path.resolve():
        raise ValueError("Judge prompt output must not overwrite the Agent report")
    reference, _ = task_reference(task)
    report = report_path.read_text(encoding="utf-8")
    if report_path.suffix.lower() in {".html", ".htm"}:
        parser = VisibleText()
        parser.feed(report)
        parser.close()
        report = parser.text()
    if not report.strip():
        raise ValueError("Agent report is empty")
    template = PROMPT.read_text(encoding="utf-8")
    values = {"{reference_list}": reference, "{agent_report_list}": report}
    if any(template.count(key) != 1 for key in values):
        raise ValueError("Judge prompt must contain each input placeholder exactly once")
    atomic_text(output, PLACEHOLDER.sub(lambda match: values[match.group()], template))


def clear_success(output_dir: Path) -> None:
    for name in ("score.json", "reward.json"):
        (output_dir / name).unlink(missing_ok=True)


def parse_answer(raw: str, reference_ids: list[str]) -> dict[str, object]:
    count = len(reference_ids)
    legacy = FINAL_ANSWER.fullmatch(raw.strip())
    results = None
    if legacy is not None:
        hits, total = map(int, legacy.groups())
    else:
        try:
            answer = json.loads(raw)
        except ValueError as error:
            raise ValueError("Judge final answer must be a JSON object or one legacy K/G line") from error
        if not isinstance(answer, dict):
            raise ValueError("Judge JSON answer must be an object")
        hits = answer.get("matched_count")
        total = answer.get("total_reference_count")
        if type(hits) is not int or type(total) is not int:
            raise ValueError("Judge counts must be integers")
        results = answer.get("reference_results")
        if not isinstance(results, list) or len(results) != count:
            raise ValueError("Judge reference_results must include every reference entry")
        for reference_id, result in zip(reference_ids, results):
            if not isinstance(result, dict) or result.get("reference_id") != reference_id:
                raise ValueError("Judge reference IDs must match the reference-report order")
            matched = result.get("matched")
            agent_ids = result.get("matched_agent_report_ids")
            reason = result.get("reason")
            if type(matched) is not bool:
                raise ValueError(f"{reference_id}: matched must be true or false")
            if (not isinstance(agent_ids, list)
                    or any(not isinstance(item, str) or not item.strip() for item in agent_ids)):
                raise ValueError(f"{reference_id}: matched_agent_report_ids must contain nonempty strings")
            if bool(agent_ids) != matched:
                raise ValueError(f"{reference_id}: supporting Agent IDs must agree with matched")
            if not isinstance(reason, str) or not reason.strip():
                raise ValueError(f"{reference_id}: reason must be a nonempty string")
        if hits != sum(result["matched"] for result in results):
            raise ValueError("Judge matched_count must equal the number of matched entries")
    if total != count or not 0 <= hits <= total:
        raise ValueError(f"Judge count {hits}/{total} does not match reference total {count}")
    score = {"hits": hits, "total": total, "score": hits, "coverage": hits / total}
    if results is not None:
        score["reference_results"] = results
    return score


def score(task: Path, answer: Path, output_dir: Path) -> None:
    ensure_output_outside_task(task, output_dir)
    if answer.resolve() in {(output_dir / name).resolve() for name in ("score.json", "reward.json")}:
        raise ValueError("Judge answer must not be a score or reward output")
    clear_success(output_dir)
    raw = answer.read_text(encoding="utf-8")
    atomic_text(output_dir / "judge_raw.txt", raw)
    reference, _ = task_reference(task)
    result = parse_answer(raw, BUG_HEADING.findall(reference))
    coverage = result["coverage"]
    try:
        atomic_json(output_dir / "score.json", result)
        atomic_json(output_dir / "reward.json", {"reward": coverage})
    except OSError:
        clear_success(output_dir)
        raise


def run(task: Path, report: Path, output_dir: Path, command: list[str]) -> None:
    ensure_output_outside_task(task, output_dir)
    prompt = output_dir / "judge_prompt.txt"
    answer = output_dir / "judge_final.txt"
    if report.resolve() in {prompt.resolve(), answer.resolve()}:
        raise ValueError("Agent report must not be a Judge output")
    clear_success(output_dir)
    if command and command[0] == "--":
        command = command[1:]
    if not command or command.count("{prompt}") != 1 or command.count("{answer}") != 1:
        raise ValueError("Judge command needs one {prompt} and one {answer} argv placeholder")
    answer.unlink(missing_ok=True)
    prepare(task, report, prompt)
    argv = [str(prompt) if arg == "{prompt}" else str(answer) if arg == "{answer}" else arg
            for arg in command]
    subprocess.run(argv, check=True)
    score(task, answer, output_dir)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    actions = parser.add_subparsers(dest="action", required=True)
    prepare_parser = actions.add_parser("prepare")
    prepare_parser.add_argument("--task", type=Path, required=True)
    prepare_parser.add_argument("--report", type=Path, required=True)
    prepare_parser.add_argument("--output", type=Path, required=True)
    score_parser = actions.add_parser("score")
    score_parser.add_argument("--task", type=Path, required=True)
    score_parser.add_argument("--answer", type=Path, required=True)
    score_parser.add_argument("--output-dir", type=Path, required=True)
    run_parser = actions.add_parser("run")
    run_parser.add_argument("--task", type=Path, required=True)
    run_parser.add_argument("--report", type=Path, required=True)
    run_parser.add_argument("--output-dir", type=Path, required=True)
    run_parser.add_argument("command", nargs=argparse.REMAINDER)
    args = parser.parse_args()
    try:
        if args.action == "prepare":
            prepare(args.task, args.report, args.output)
        elif args.action == "score":
            score(args.task, args.answer, args.output_dir)
        else:
            run(args.task, args.report, args.output_dir, args.command)
    except (OSError, ValueError, KeyError, json.JSONDecodeError, subprocess.CalledProcessError) as error:
        print(f"judge: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
