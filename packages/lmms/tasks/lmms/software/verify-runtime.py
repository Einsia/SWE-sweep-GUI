#!/usr/bin/env python3
"""Validate and optionally extract the fixed LMMS runtime, never source code."""
import argparse, hashlib, json, shutil, tarfile
from pathlib import Path
PREFIX = 'opt/swe-gui/app'
def digest(f):
    h=hashlib.sha256()
    for b in iter(lambda:f.read(1024*1024),b''): h.update(b)
    return h.hexdigest()
def main():
    ap=argparse.ArgumentParser();ap.add_argument('--extract',type=Path);args=ap.parse_args()
    package=Path(__file__).resolve().parent;m=json.loads((package/'runtime-provenance.json').read_text());archive=package/m['runtime_archive']
    with archive.open('rb') as f:
        if digest(f)!=m['runtime_archive_sha256']:raise ValueError('runtime archive SHA256 mismatch')
    if archive.stat().st_size!=m['runtime_archive_bytes']:raise ValueError('runtime archive size mismatch')
    with (package/'launcher.sh').open('rb') as f:
        if digest(f)!=m['launcher_sha256']:raise ValueError('launcher SHA256 mismatch')
    with tarfile.open(archive,'r:gz') as t:
        members=t.getmembers();seen=set();by_name={}
        for entry in members:
            name=entry.name
            if name.startswith('/') or any(x in ('','.','..') for x in name.split('/')):raise ValueError('unsafe archive member: '+name)
            if name in seen:raise ValueError('duplicate archive member: '+name)
            seen.add(name);by_name[name]=entry
            if not (entry.isfile() or entry.isdir()):raise ValueError('unsupported archive member type: '+name)
            if name in ('opt/swe-gui/apps','opt/swe-gui/bin'):
                if not entry.isdir():raise ValueError('unexpected parent member')
            elif name!=PREFIX and not name.startswith(PREFIX+'/'):raise ValueError('archive member outside app tree: '+name)
        for name in by_name:
            for parent in Path(name).parents:
                if str(parent) in by_name and not by_name[str(parent)].isdir():raise ValueError('member beneath non-directory: '+name)
        for rel,expected in m['key_files_sha256'].items():
            entry=by_name[PREFIX+'/'+rel]
            if not entry.isfile() or digest(t.extractfile(entry))!=expected:raise ValueError('runtime key hash mismatch: '+rel)
        if args.extract:
            out=args.extract
            if out.is_symlink() or not out.is_dir() or any(out.iterdir()):raise ValueError('extract target must be fresh empty directory')
            for entry in members:
                if not entry.name.startswith(PREFIX+'/'):continue
                p=out/entry.name[len(PREFIX)+1:];p.parent.mkdir(parents=True,exist_ok=True,mode=0o755)
                if entry.isdir():p.mkdir(exist_ok=True,mode=0o755)
                else:
                    with t.extractfile(entry) as src,p.open('xb') as target:shutil.copyfileobj(src,target)
                    p.chmod(0o755 if entry.mode&0o111 else 0o644)
    print(json.dumps({'status':'passed','members':len(members),'archive_sha256':m['runtime_archive_sha256'],'extracted_app_only':bool(args.extract)}))
if __name__=='__main__':main()
