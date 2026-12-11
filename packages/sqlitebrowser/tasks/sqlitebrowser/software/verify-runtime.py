#!/usr/bin/env python3
"""Validate the fixed SQLite Browser archive; optionally unpack its app tree."""
import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import shutil
import tarfile

PREFIX = 'opt/swe-gui/app'
PARENTS = {'opt/swe-gui/apps', 'opt/swe-gui/bin'}


def digest(stream):
    h = hashlib.sha256()
    for chunk in iter(lambda: stream.read(1024 * 1024), b''):
        h.update(chunk)
    return h.hexdigest()


def check_archive(archive, manifest):
    with archive.open('rb') as stream:
        if digest(stream) != manifest['runtime_archive_sha256']:
            raise ValueError('runtime archive SHA256 mismatch')
    if archive.stat().st_size != manifest['runtime_archive_bytes']:
        raise ValueError('runtime archive size mismatch')
    with tarfile.open(archive, 'r:gz') as tar:
        members = tar.getmembers()
        if len(members) != manifest['runtime_archive_members']:
            raise ValueError('runtime archive member count mismatch')
        by_name = {}
        for m in members:
            name = m.name
            if name.startswith('/') or any(p in ('', '.', '..') for p in name.split('/')):
                raise ValueError('unsafe archive path: ' + name)
            if name in by_name:
                raise ValueError('duplicate archive path: ' + name)
            if not (name == PREFIX or name.startswith(PREFIX + '/') or name in PARENTS):
                raise ValueError('archive path outside app allowlist: ' + name)
            # This specific bundle has no links: reject symlinks, hardlinks,
            # devices and every other type rather than interpreting them.
            if not (m.isfile() or m.isdir()):
                raise ValueError('unsupported archive entry: ' + name)
            if name in PARENTS | {PREFIX} and not m.isdir():
                raise ValueError('runtime root must be a directory: ' + name)
            by_name[name] = m
        for name in by_name:
            for parent in PurePosixPath(name).parents:
                if str(parent) in by_name and not by_name[str(parent)].isdir():
                    raise ValueError('archive entry below a non-directory: ' + name)
        for relative, expected in manifest['key_files_sha256'].items():
            member = by_name[PREFIX + '/' + relative]
            if not member.isfile() or digest(tar.extractfile(member)) != expected:
                raise ValueError('runtime key file SHA256 mismatch: ' + relative)
        executable = by_name[PREFIX + '/bin/sqlitebrowser']
        if not executable.mode & 0o111:
            raise ValueError('runtime binary lacks executable mode')
        snapshot = json.load(tar.extractfile(by_name[PREFIX + '/manuals/SNAPSHOT.json']))
        if snapshot['source_commit'] != manifest['source_commit']:
            raise ValueError('runtime source identity mismatch')
        return members


def extract_app(archive, destination, members):
    if destination.is_symlink() or not destination.is_dir() or any(destination.iterdir()):
        raise ValueError('extraction requires a fresh empty real directory')
    # Validate first; copy only the original app tree into the controlled stage.
    # Archive ownership, modes, empty outside directories and links are not applied.
    with tarfile.open(archive, 'r:gz') as tar:
        for m in members:
            if not m.name.startswith(PREFIX + '/'):
                continue
            target = destination / m.name[len(PREFIX) + 1:]
            target.parent.mkdir(parents=True, exist_ok=True, mode=0o755)
            if m.isdir():
                target.mkdir(exist_ok=True, mode=0o755)
            else:
                with tar.extractfile(m) as source, target.open('xb') as output:
                    shutil.copyfileobj(source, output)
                target.chmod(0o755 if m.mode & 0o111 else 0o644)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--extract', type=Path)
    args = parser.parse_args()
    package = Path(__file__).resolve().parent
    manifest = json.loads((package / 'runtime-provenance.json').read_text())
    archive = package / manifest['runtime_archive']
    members = check_archive(archive, manifest)
    for name, expected in [('launcher.sh', manifest['launcher_sha256']),
                           ('sqlitebrowser.desktop', manifest['desktop_sha256']),
                           ]:
        with (package / name).open('rb') as stream:
            if digest(stream) != expected:
                raise ValueError('package file SHA256 mismatch: ' + name)
    if args.extract:
        extract_app(archive, args.extract, members)
    print(json.dumps({'status': 'passed', 'archive_sha256': manifest['runtime_archive_sha256'],
                      'members': len(members), 'extracted_app_only': bool(args.extract)}))


if __name__ == '__main__':
    main()
