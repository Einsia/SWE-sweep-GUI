"""Exercise directory upload permissions locally without SSH or cloud calls."""
from __future__ import annotations

import ast
from pathlib import Path
import shlex
import shutil
import stat
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]


def upload_function(source: Path) -> ast.FunctionDef:
    return next(node for node in ast.parse(source.read_text()).body
                if isinstance(node, ast.FunctionDef) and node.name == "upload_dir")


class UploadPermissionTests(unittest.TestCase):
    def test_all_packages_use_the_same_upload_permissions(self):
        sources = sorted(ROOT.glob("packages/*/runtime/fleet.py"))
        self.assertEqual(len(sources), 110)
        implementations = {ast.dump(upload_function(path), include_attributes=False)
                           for path in sources}
        self.assertEqual(len(implementations), 1)

    def test_private_source_permissions_allow_guest_reads_and_keep_private_uploads_private(self):
        node = upload_function(ROOT / "packages/fsearch/runtime/fleet.py")
        for guest_target, directory_mode, file_mode in (("/opt/swe-gui/network", 0o755, 0o644),
                                                       ("/home/qa/work/input", 0o700, 0o600)):
            with self.subTest(target=guest_target), tempfile.TemporaryDirectory() as temporary:
                base = Path(temporary)
                source = base / "source"
                nested = source / "nested"
                nested.mkdir(parents=True)
                plain = nested / "guest_checks.py"
                executable = nested / "run.sh"
                shared = nested / "data.json"
                plain.write_text("print('guest check')\n")
                executable.write_text("#!/bin/sh\nexit 0\n")
                shared.write_text("{}\n")
                for path, mode in ((source, 0o700), (nested, 0o700), (plain, 0o600),
                                   (executable, 0o700), (shared, 0o666)):
                    path.chmod(mode)
                before = {path.relative_to(source): (stat.S_IMODE(path.stat().st_mode),
                          path.read_bytes() if path.is_file() else None)
                          for path in (source, *source.rglob("*"))}
                transfer = base / "transfer"
                shutil.copytree(source, transfer)
                destination = base / "destination"
                scripts = []
                namespace = {"Path": Path, "shlex": shlex, "guest_path": lambda value: value,
                             "guest_parent_command": lambda _: "true",
                             "upload_to_user": lambda *args, **kwargs: str(transfer),
                             "remote_exec": lambda record, session, script, **kwargs: scripts.append(script)}
                exec(compile(ast.Module(body=[node], type_ignores=[]), "upload_dir", "exec"), namespace)
                namespace["upload_dir"]({}, base, source, guest_target)
                self.assertEqual(len(scripts), 1)
                script = scripts[0].replace(shlex.quote(guest_target), shlex.quote(str(destination)))
                # Ownership is guest-specific. Exercise the real install/cp/chmod operations
                # on temporary local files while leaving ownership unchanged.
                helpers = """
set -euo pipefail
install() {
    local args=()
    while (($#)); do
        case "$1" in
            -o|-g) shift 2 ;;
            *) args+=("$1"); shift ;;
        esac
    done
    command install "${args[@]}"
}
chown() { :; }
"""
                subprocess.run(["bash", "-n"], input=script, text=True, check=True)
                subprocess.run(["bash", "-c", helpers + script], check=True)
                self.assertFalse(transfer.exists())
                for relative, (original_mode, content) in before.items():
                    original = source / relative
                    copied = destination / relative
                    self.assertEqual(stat.S_IMODE(original.stat().st_mode), original_mode)
                    expected = directory_mode if original.is_dir() or original_mode & 0o111 else file_mode
                    self.assertEqual(stat.S_IMODE(copied.stat().st_mode), expected)
                    if content is not None:
                        self.assertEqual(copied.read_bytes(), content)
                        self.assertEqual(original.read_bytes(), content)


if __name__ == "__main__":
    unittest.main()
