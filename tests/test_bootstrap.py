"""Regression checks for fresh EC2 bootstrap; no cloud resources are created."""
from __future__ import annotations

import ast
from collections import Counter
import importlib.util
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import Mock, patch

ROOT = Path(__file__).resolve().parents[1]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "packages/fsearch"))
from runtime import fleet


class BootstrapTests(unittest.TestCase):
    def setUp(self):
        self.record = {"bootstrap_mode": "direct_ssh", "ssh_user": "ubuntu",
                       "session_dir": "/tmp/test-fresh-session", "instance_id": "i-0123456789abcdef0",
                       "private_ip": "192.0.2.1", "image_validation": "tag"}
        self.env = patch.dict(os.environ, {"AWS_SSH_PRIVATE_KEY": "/tmp/test-key"}, clear=True)
        self.env.start()
        self.addCleanup(self.env.stop)

    def bootstrap_with(self, replies):
        with patch.object(fleet.subprocess, "run", side_effect=replies) as run, \
                patch.object(fleet.time, "sleep"):
            result = fleet.bootstrap(self.record)
        return result, run

    def test_connection_retry_then_cloud_init(self):
        result, run = self.bootstrap_with([subprocess.CompletedProcess([], 255),
                                          subprocess.CompletedProcess([], 0),
                                          subprocess.CompletedProcess([], 0)])
        self.assertTrue(result["cloud_init_complete"])
        self.assertEqual(run.call_count, 3)
        self.assertIn("cloud-init status --wait", run.call_args_list[-1].args[0][-1])

    def test_connection_timeout_can_recover(self):
        result, run = self.bootstrap_with([subprocess.TimeoutExpired("ssh", 30),
                                          subprocess.CompletedProcess([], 0),
                                          subprocess.CompletedProcess([], 0)])
        self.assertTrue(result["direct_ssh_verified"])
        self.assertEqual(run.call_count, 3)

    def test_identity_or_sudo_failure_is_terminal(self):
        for code in (125, 126):
            with self.subTest(code=code), patch.object(fleet.subprocess, "run", return_value=
                    subprocess.CompletedProcess([], code)) as run:
                with self.assertRaisesRegex(RuntimeError, "identity, account or sudo"):
                    fleet.bootstrap(self.record)
                self.assertEqual(run.call_count, 1)

    def test_retry_deadline_is_bounded(self):
        with patch.object(fleet.time, "monotonic", side_effect=[0, 0, 601]), \
                patch.object(fleet.subprocess, "run", return_value=subprocess.CompletedProcess([], 255)) as run:
            with self.assertRaisesRegex(TimeoutError, "600 seconds"):
                fleet.bootstrap(self.record)
            self.assertEqual(run.call_count, 1)

    def test_cloud_init_failure_is_terminal(self):
        with patch.object(fleet.subprocess, "run", side_effect=[subprocess.CompletedProcess([], 0),
                                                               subprocess.CompletedProcess([], 2)]) as run:
            with self.assertRaisesRegex(RuntimeError, "Cloud-init"):
                fleet.bootstrap(self.record)
            self.assertEqual(run.call_count, 2)

    def test_guest_validation_failure_is_terminal(self):
        self.record["image_validation"] = "guest"
        with patch.object(fleet.subprocess, "run", side_effect=[subprocess.CompletedProcess([], 0),
                subprocess.CompletedProcess([], 0), subprocess.CompletedProcess([], 1)]) as run:
            with self.assertRaisesRegex(RuntimeError, "compatibility"):
                fleet.bootstrap(self.record)
            self.assertEqual(run.call_count, 3)

    def test_guest_validation_success_and_shell_syntax(self):
        self.record["image_validation"] = "guest"
        result, run = self.bootstrap_with([subprocess.CompletedProcess([], 0)] * 3)
        self.assertTrue(result["guest_compatibility_verified"])
        for call in run.call_args_list:
            subprocess.run(["bash", "-n"], input=call.args[0][-1], text=True, check=True)

    def test_public_key_pair_and_user_data(self):
        with tempfile.TemporaryDirectory() as temporary:
            key = Path(temporary) / "key"
            subprocess.run(["ssh-keygen", "-q", "-t", "ed25519", "-N", "", "-f", str(key)], check=True)
            settings = {"AWS_SSH_PRIVATE_KEY": str(key), "AWS_SSH_PUBLIC_KEY_FILE": str(key) + ".pub"}
            with patch.dict(os.environ, settings, clear=True):
                public = fleet.configured_public_key()
                identity = {"ssh_user": "ubuntu", "ssh_public_key_sha256": fleet.public_key_digest(public)}
                script = fleet.instance_user_data(identity)
                subprocess.run(["bash", "-n"], input=script, text=True, check=True)
                self.assertIn(public, script)
                self.assertNotIn(key.read_text(), script)
                self.assertIn("swe-sweep-gui-expiry", script)
                self.assertIn('test "$(id -u "$ssh_user")" = 1000', script)
                identity["ssh_public_key_sha256"] = "changed"
                with self.assertRaisesRegex(ValueError, "differs"):
                    fleet.instance_user_data(identity)
                other = Path(temporary) / "other"
                subprocess.run(["ssh-keygen", "-q", "-t", "ed25519", "-N", "", "-f", str(other)], check=True)
                os.environ["AWS_SSH_PUBLIC_KEY_FILE"] = str(other) + ".pub"
                with self.assertRaisesRegex(ValueError, "does not match"):
                    fleet.configured_public_key()
                Path(str(other) + ".pub").write_text(public + "\n" + public + "\n")
                with self.assertRaisesRegex(ValueError, "exactly one"):
                    fleet.configured_public_key()

    def test_public_key_config_does_not_require_ec2_key_name(self):
        with tempfile.TemporaryDirectory() as temporary:
            private = Path(temporary) / "key"
            private.touch()
            settings = {"AWS_REGION": "us-west-2", "AWS_IMAGE_ID": "ami-0123456789abcdef0",
                        "AWS_SUBNET_ID": "subnet-test", "AWS_SECURITY_GROUP_ID": "sg-test",
                        "AWS_SSH_PRIVATE_KEY": str(private), "AWS_SSH_PUBLIC_KEY_FILE": str(private) + ".pub",
                        "AWS_IMAGE_VALIDATION": "guest"}
            with patch.dict(os.environ, settings, clear=True):
                self.assertEqual(fleet.load_env(None)["image_validation"], "guest")
                os.environ["AWS_IMAGE_VALIDATION"] = "skip"
                with self.assertRaisesRegex(ValueError, "tag or guest"):
                    fleet.load_env(None)

    def test_untagged_image_requires_explicit_guest_validation(self):
        ec2 = Mock()
        ec2.describe_images.return_value = {"Images": [{"State": "available", "Architecture": "x86_64",
            "VirtualizationType": "hvm", "RootDeviceType": "ebs", "RootDeviceName": "/dev/sda1"}]}
        ec2.describe_subnets.return_value = {"Subnets": [{"State": "available", "AvailableIpAddressCount": 1,
                                                          "VpcId": "vpc-test", "SubnetId": "subnet-test"}]}
        ec2.describe_security_groups.return_value = {"SecurityGroups": [{"VpcId": "vpc-test", "GroupId": "sg-test"}]}
        info = {"image_id": "ami-0123456789abcdef0"}
        with patch.dict(os.environ, {"AWS_SUBNET_ID": "subnet-test", "AWS_SECURITY_GROUP_ID": "sg-test"}):
            with self.assertRaisesRegex(ValueError, "build marker"):
                fleet.cloud_preflight(ec2, info)
            result = fleet.cloud_preflight(ec2, {**info, "image_validation": "guest"})
            self.assertTrue(result["guest_validation_pending"])
            self.assertFalse(result["cloud_mutation"])
            ec2.describe_key_pairs.assert_not_called()
            ec2.run_instances.assert_not_called()

    def test_new_logic_matches_all_packages(self):
        expected = 110
        packages = list(ROOT.glob("packages/*/runtime/fleet.py"))
        self.assertEqual(len(packages), expected)
        for name in ("configured_public_key", "public_key_digest", "instance_user_data", "bootstrap"):
            implementations = Counter()
            for path in packages:
                tree = ast.parse(path.read_text())
                node = next(node for node in tree.body if isinstance(node, ast.FunctionDef) and node.name == name)
                implementations[ast.dump(node, include_attributes=False)] += 1
            self.assertEqual(list(implementations.values()), [expected], name)

    def test_resource_ownership_requires_project_and_session_tags(self):
        identity = {"owner": "swe-sweep-gui-test-owner", "app": "fsearch",
                    "session_id": "test-session", "image_id": "ami-0123456789abcdef0"}
        tags = {"TaskOwner": identity["owner"], "TaskApp": identity["app"],
                "TaskSession": identity["session_id"], "ManagedBy": "SWE-sweep-GUI",
                "SWESweepGUIBundle": "swe-sweep-gui"}

        def instance(values):
            return {"ImageId": identity["image_id"],
                    "Tags": [{"Key": key, "Value": value} for key, value in values.items()]}

        fleet.check_instance(instance(tags), identity)
        for key in ("ManagedBy", "TaskOwner", "TaskApp", "TaskSession", "SWESweepGUIBundle"):
            with self.subTest(key=key), self.assertRaisesRegex(ValueError, "ownership tags"):
                fleet.check_instance(instance({**tags, key: "unrelated-resource"}), identity)

    def test_desktop_control_listener_blocks_setup_before_system_changes(self):
        marker = "# A desktop control listener is incompatible with the isolated testing account."
        implementations = set()
        for package in ROOT.glob("packages/*"):
            for relative, first_change in (("runtime/guest_setup.sh", "root_partition="),
                                           ("runtime/images/provision.sh", "apt-get update")):
                source = (package / relative).read_text()
                start = source.index(marker)
                end = source.index("\nfi\n", start) + len("\nfi\n")
                self.assertLess(start, source.index(first_change))
                implementations.add(source[start:end])
        self.assertEqual(len(implementations), 1)
        guard = implementations.pop()
        cases = (("return 0", 0), ("printf 'tcp LISTEN 0.0.0.0:5000\\n'", 2),
                 ("printf 'udp UNCONN 0.0.0.0:5000\\n'", 2), ("return 7", 7))
        for reply, expected in cases:
            with self.subTest(reply=reply):
                script = "set -euo pipefail\nss() { " + reply + "; }\n" + guard + "printf setup-allowed"
                result = subprocess.run(["bash", "-c", script], capture_output=True, text=True)
                self.assertEqual(result.returncode, expected)
                self.assertEqual("setup-allowed" in result.stdout, expected == 0)


if __name__ == "__main__":
    unittest.main()
