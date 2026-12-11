#!/usr/bin/env python3
"""Fetch the large, per-task SWE-sweep-GUI files from Hugging Face."""

import argparse
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import sys
import tempfile


sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parent.parent
INDEX = ROOT / "asset-files.json"


def safe_target(task_id: str, relative: str) -> Path:
    if not isinstance(relative, str):
        raise ValueError("asset path is not a string")
    path = PurePosixPath(relative)
    parts = path.parts
    if (path.is_absolute() or relative != path.as_posix() or ".." in parts or "\\" in relative or
            len(parts) < 6 or
            parts[:5] != ("packages", task_id, "tasks", task_id, "software")):
        raise ValueError(f"unsafe asset path: {relative}")
    target = ROOT.joinpath(*parts)
    current = ROOT
    for part in parts:
        current = current / part
        if current.is_symlink():
            raise ValueError(f"symbolic link in asset path: {relative}")
    return target


def load_index() -> dict:
    with INDEX.open(encoding="utf-8") as stream:
        index = json.load(stream)
    if (not isinstance(index, dict) or index.get("repo_type") != "dataset" or
            not isinstance(index.get("repo_id"), str) or
            not isinstance(index.get("applications"), dict)):
        raise ValueError("invalid asset-files.json")
    for task_id, files in index["applications"].items():
        if not isinstance(task_id, str) or not re.fullmatch(r"[a-z0-9][a-z0-9-]*", task_id):
            raise ValueError("invalid task ID in asset-files.json")
        if not isinstance(files, list):
            raise ValueError(f"invalid file list for {task_id}")
        seen = set()
        for item in files:
            if not isinstance(item, dict) or not isinstance(item.get("executable"), bool):
                raise ValueError(f"invalid asset entry for {task_id}")
            relative = item.get("path")
            safe_target(task_id, relative)
            if relative in seen:
                raise ValueError(f"duplicate asset path: {relative}")
            seen.add(relative)
    return index


def cache_directory(option: str | None) -> Path:
    if option:
        cache = Path(option).expanduser()
    elif os.environ.get("HF_HUB_CACHE"):
        cache = Path(os.environ["HF_HUB_CACHE"]).expanduser()
    elif os.environ.get("HF_HOME"):
        cache = Path(os.environ["HF_HOME"]).expanduser() / "hub"
    else:
        cache = Path.home() / ".cache" / "huggingface" / "hub"
    cache = cache.resolve()
    if cache == ROOT or ROOT in cache.parents or cache in ROOT.parents:
        raise ValueError("Hugging Face cache must be outside the checkout")
    return cache


def copy_asset(source: str, target: Path, executable: bool) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    relative = target.relative_to(ROOT)
    safe_target(relative.parts[1], relative.as_posix())
    if target.exists() and not target.is_file():
        raise ValueError(f"asset target is not a regular file: {target.relative_to(ROOT)}")
    temporary = None
    try:
        with tempfile.NamedTemporaryFile(dir=target.parent, prefix=".fetch-", delete=False) as output:
            temporary = Path(output.name)
            with open(source, "rb") as downloaded:
                shutil.copyfileobj(downloaded, output, length=1024 * 1024)
        temporary.chmod(0o755 if executable else 0o644)
        temporary.replace(target)
    finally:
        if temporary is not None:
            temporary.unlink(missing_ok=True)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("task_ids", nargs="*", metavar="task-id")
    parser.add_argument("--all", action="store_true", help="fetch assets for every task")
    parser.add_argument("--list", action="store_true", help="list available task IDs")
    parser.add_argument("--cache-dir", help="Hugging Face cache outside this checkout")
    parser.add_argument("--token-file", type=Path, help="file containing an HF access token")
    args = parser.parse_args()
    if sum((bool(args.task_ids), args.all, args.list)) != 1:
        parser.error("provide task IDs, --all, or --list")
    try:
        index = load_index()
        applications = index["applications"]
        if args.list:
            print("\n".join(applications))
            return 0
        task_ids = list(applications) if args.all else list(dict.fromkeys(args.task_ids))
        unknown = [task for task in task_ids if task not in applications]
        if unknown:
            raise ValueError(f"unknown task ID(s): {', '.join(unknown)}")
        cache = cache_directory(args.cache_dir)
        token = None
        hf_hub_download = None
        for task_id in task_ids:
            files = applications[task_id]
            print(f"{task_id}: {len(files)} asset(s)", flush=True)
            for item in files:
                relative = item["path"]
                target = safe_target(task_id, relative)
                if target.is_file():
                    print(f"  skip {relative}", flush=True)
                    continue
                if target.exists():
                    raise ValueError(f"asset target is not a regular file: {relative}")
                print(f"  fetch {relative}", flush=True)
                if hf_hub_download is None:
                    if args.token_file:
                        token = args.token_file.expanduser().read_text(encoding="utf-8").strip()
                        if not token:
                            raise ValueError("token file is empty")
                    try:
                        from huggingface_hub import hf_hub_download
                    except ImportError:
                        raise RuntimeError("install huggingface_hub to fetch assets") from None
                try:
                    source = hf_hub_download(repo_id=index["repo_id"], repo_type="dataset",
                                             filename=relative, cache_dir=cache, token=token)
                except Exception as error:
                    status = getattr(getattr(error, "response", None), "status_code", None)
                    if status in (401, 403):
                        raise RuntimeError("Hugging Face access denied; check dataset access and token") from None
                    raise RuntimeError(f"Hugging Face download failed for {relative}; check network and dataset access") from None
                copy_asset(source, target, item["executable"])
        return 0
    except (OSError, ValueError, RuntimeError, json.JSONDecodeError) as error:
        print(f"fetch_assets: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
