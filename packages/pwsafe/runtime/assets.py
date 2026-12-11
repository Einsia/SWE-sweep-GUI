"""Validate the fixed offline manual archive before uploading it to a guest."""

from pathlib import Path, PurePosixPath
import tarfile


def validate_manual_archive(path: Path) -> int:
    names: set[str] = set()
    with tarfile.open(path, "r:gz") as archive:
        for member in archive:
            relative = PurePosixPath(member.name)
            if (not member.isfile() or relative.is_absolute() or ".." in relative.parts
                    or relative.as_posix() != member.name or member.name in names):
                raise ValueError(f"unsafe or duplicate manual archive member: {member.name}")
            names.add(member.name)
    if not {"README.md", "provenance.json"}.issubset(names):
        raise ValueError("manual archive lacks its entry point or provenance")
    return len(names)
