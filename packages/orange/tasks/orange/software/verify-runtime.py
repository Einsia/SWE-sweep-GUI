#!/usr/bin/env python3
"""Validate the pinned Orange payload and optionally extract its app tree only."""
import argparse
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import posixpath
import shutil
import tarfile

PREFIX = "opt/swe-gui/apps/orange"
LAUNCHER = "opt/swe-gui/bin/orange"
ALIAS = "opt/swe-gui/app/bin/orange"
PARENTS = {"opt/swe-gui/app", "opt/swe-gui/app/bin", "opt/swe-gui/apps", "opt/swe-gui/bin"}

def digest(stream):
    h = hashlib.sha256()
    for block in iter(lambda: stream.read(1024 * 1024), b""):
        h.update(block)
    return h.hexdigest()

def check_archive(archive, manifest):
    with archive.open("rb") as stream:
        if digest(stream) != manifest["runtime_archive_sha256"]:
            raise ValueError("runtime archive SHA256 mismatch")
    if archive.stat().st_size != manifest["runtime_archive_bytes"]:
        raise ValueError("runtime archive size mismatch")
    with tarfile.open(archive, "r:gz") as tar:
        members = tar.getmembers()
        by_name = {}
        for m in members:
            name = m.name
            parts = name.split("/")
            if name.startswith("/") or any(p in ("", ".", "..") for p in parts):
                raise ValueError("unsafe archive path: " + name)
            if name in by_name:
                raise ValueError("duplicate archive path: " + name)
            if not (name == PREFIX or name.startswith(PREFIX + "/") or name in PARENTS | {LAUNCHER, ALIAS}):
                raise ValueError("archive path outside runtime allowlist: " + name)
            if not (m.isfile() or m.isdir() or m.issym()) or m.islnk():
                raise ValueError("unsupported archive entry type: " + name)
            if name in PARENTS and not m.isdir():
                raise ValueError("runtime ancestor is not a directory: " + name)
            by_name[name] = m
        for name, m in by_name.items():
            for parent in PurePosixPath(name).parents:
                if str(parent) in by_name and not by_name[str(parent)].isdir():
                    raise ValueError("archive entry beneath a non-directory: " + name)
            if not m.issym():
                continue
            if name == ALIAS:
                if m.linkname != "/" + LAUNCHER:
                    raise ValueError("unexpected launcher alias")
                continue
            external_python_links = {
                PREFIX + "/venv/bin/python": "python3.10",
                PREFIX + "/venv/bin/python3": "python3.10",
                PREFIX + "/venv/bin/python3.10": "/usr/bin/python3.10",
            }
            if name in external_python_links:
                if m.linkname != external_python_links[name]:
                    raise ValueError("unexpected Python interpreter link: " + name)
                continue
            target = m.linkname
            if target.startswith("/"):
                raise ValueError("absolute runtime symlink: " + name)
            target = posixpath.normpath(posixpath.join(posixpath.dirname(name), target))
            seen = {name}
            while True:
                if not target.startswith(PREFIX + "/") or target not in by_name:
                    raise ValueError("runtime symlink escapes or has missing target: " + name)
                if target in seen:
                    raise ValueError("runtime symlink cycle: " + name)
                seen.add(target)
                other = by_name[target]
                if not other.issym():
                    break
                if other.linkname.startswith("/"):
                    raise ValueError("absolute runtime symlink in chain: " + name)
                target = posixpath.normpath(posixpath.join(posixpath.dirname(target), other.linkname))
        for relative, expected in manifest["key_files_sha256"].items():
            member = by_name[PREFIX + "/" + relative]
            if not member.isfile() or digest(tar.extractfile(member)) != expected:
                raise ValueError("key runtime file SHA256 mismatch: " + relative)
        launcher = by_name[LAUNCHER]
        if not launcher.isfile() or digest(tar.extractfile(launcher)) != manifest["launcher_sha256"]:
            raise ValueError("payload launcher SHA256 mismatch")
        receipt = json.load(tar.extractfile(by_name[PREFIX + "/install-receipt.json"]))
        for key in ("source_archive_sha256", "source_commit", "qt_version", "orange3_version", "pyqt5_version"):
            if receipt[key] != manifest[key]:
                raise ValueError("runtime receipt identity mismatch: " + key)
        if receipt["python_version"] != manifest["build_python_version"]:
            raise ValueError("runtime receipt Python build version mismatch")
        freeze = tar.extractfile(by_name[PREFIX + "/installed-packages.txt"]).read().decode()
        def normalized(name):
            import re
            return re.sub(r"[-_.]+", "-", name).lower()
        observed = {normalized(line.split("==", 1)[0]): line.split("==", 1)[1]
                    for line in freeze.splitlines() if "==" in line}
        for name, expected in manifest["runtime_dependencies"].items():
            if observed.get(normalized(name)) != expected:
                raise ValueError("runtime dependency version mismatch: " + name)
        return members

def extract_app(archive, destination, members):
    if destination.is_symlink() or not destination.is_dir() or any(destination.iterdir()):
        raise ValueError("extraction directory must be a fresh empty real directory")
    # All member paths and symlink chains were checked before writing. Create
    # files/directories before symlinks and never extract aliases or other roots.
    with tarfile.open(archive, "r:gz") as tar:
        selected = [m for m in members if m.name.startswith(PREFIX + "/")]
        for m in selected:
            if m.issym():
                continue
            relative = m.name[len(PREFIX) + 1:]
            target = destination / relative
            target.parent.mkdir(parents=True, exist_ok=True, mode=0o755)
            if m.isdir():
                target.mkdir(exist_ok=True, mode=0o755)
            else:
                with tar.extractfile(m) as source, target.open("xb") as output:
                    shutil.copyfileobj(source, output)
                target.chmod(0o755 if m.mode & 0o111 else 0o644)
        for m in selected:
            if m.issym():
                target = destination / m.name[len(PREFIX) + 1:]
                target.parent.mkdir(parents=True, exist_ok=True, mode=0o755)
                target.symlink_to(m.linkname)

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--extract", type=Path)
    args = parser.parse_args()
    package = Path(__file__).resolve().parent
    manifest = json.loads((package / "runtime-provenance.json").read_text())
    archive = package / manifest["runtime_archive"]
    members = check_archive(archive, manifest)
    with (package / "launcher.sh").open("rb") as stream:
        if digest(stream) != manifest["launcher_sha256"]:
            raise ValueError("package launcher SHA256 mismatch")
    if args.extract:
        extract_app(archive, args.extract, members)
    print(json.dumps({"status": "passed", "archive_sha256": manifest["runtime_archive_sha256"],
                      "members": len(members), "extracted_app_only": bool(args.extract)}))

if __name__ == "__main__":
    main()
