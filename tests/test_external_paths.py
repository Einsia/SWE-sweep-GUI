"""Keep private configuration and generated files outside distributed code."""
from __future__ import annotations

import ast
from pathlib import Path
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]


def load_functions(source: Path, names: tuple[str, ...], package: Path) -> dict:
    tree = ast.parse(source.read_text())
    nodes = [node for node in tree.body
             if isinstance(node, ast.FunctionDef) and node.name in names]
    if {node.name for node in nodes} != set(names):
        raise AssertionError(f"Missing path validation in {source}")
    namespace = {"Path": Path, "ROOT": package, "PACKAGE": package}
    exec(compile(ast.Module(body=nodes, type_ignores=[]), str(source), "exec"), namespace)
    return namespace


class ExternalPathTests(unittest.TestCase):
    def test_all_packages_protect_git_and_exported_checkouts(self):
        with tempfile.TemporaryDirectory() as directory:
            base = Path(directory)
            for marker in (".git", "asset-files.json", None):
                checkout = base / ({".git": "git-checkout", "asset-files.json": "export"}.get(
                    marker, "standalone"))
                checkout.mkdir()
                package = checkout / "packages" / "sample" if marker else checkout
                package.mkdir(parents=True, exist_ok=True)
                if marker:
                    (checkout / marker).touch()
                external = base / "private" / "credentials.txt"
                external.parent.mkdir(exist_ok=True)
                external.touch()
                inside = checkout / "private" / "credentials.txt"
                inside.parent.mkdir(exist_ok=True)
                inside.touch()
                alias = base / ("alias-" + (marker or "standalone"))
                alias.symlink_to(checkout, target_is_directory=True)
                for source in sorted(ROOT.glob("packages/*/runtime/controller.py")) + sorted(
                        ROOT.glob("packages/*/runtime/images/build.py")):
                    with self.subTest(source=source, layout=marker):
                        check = load_functions(source, ("require_external",), package)["require_external"]
                        self.assertEqual(check(external, "credentials"), external)
                        for target in (package / "output", checkout / "output", inside,
                                       alias / "output", checkout / "sibling" / "../output"):
                            with self.assertRaisesRegex(ValueError, "outside the checkout"):
                                check(target, "private path")

    def test_credentials_and_outputs_apply_the_boundary(self):
        with tempfile.TemporaryDirectory() as directory:
            base = Path(directory)
            checkout = base / "checkout"
            package = checkout / "packages" / "sample"
            package.mkdir(parents=True)
            (checkout / ".git").touch()
            config = base / "config"
            config.mkdir()
            (config / "key").touch()
            (checkout / "key").touch()
            (config / "linked-key").symlink_to(checkout / "key")
            for source in sorted(ROOT.glob("packages/*/runtime/controller.py")):
                with self.subTest(source=source):
                    functions = load_functions(source, ("require_external", "_required_file",
                                                        "validate_output"), package)
                    self.assertEqual(functions["_required_file"](config, "key", "API key"),
                                     config / "key")
                    with self.assertRaisesRegex(ValueError, "outside the checkout"):
                        functions["_required_file"](config, "linked-key", "API key")
                    with self.assertRaisesRegex(ValueError, "outside the checkout"):
                        functions["validate_output"](checkout / "results")
                    self.assertEqual(functions["validate_output"](base / "results"), base / "results")
                    with self.assertRaises(FileExistsError):
                        functions["validate_output"](config)


if __name__ == "__main__":
    unittest.main()
