#!/usr/bin/env python3
"""Build an owned SWESweepGUI desktop AMI from an exact Canonical Jammy AMI."""
from __future__ import annotations

import argparse
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
import time
from uuid import uuid4

from botocore.exceptions import ClientError


PACKAGE = Path(__file__).resolve().parents[2]
PROVISION = Path(__file__).with_name("provision.sh")
CANONICAL = "099720109477"
BASE_TAG = "SWESweepGUIBaseCompatible"
SOURCE_NAME = "ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-"


def save(path: Path, data: dict) -> None:
    temporary = path.with_name(path.name + ".tmp")
    temporary.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n")
    temporary.replace(path)


def require_external(path: Path, label: str) -> Path:
    package = PACKAGE.resolve()
    boundary = next((candidate for candidate in (package, *package.parents)
                     if (candidate / ".git").is_file()
                     or (candidate / ".git" / "HEAD").is_file()
                     or ((candidate / "asset-files.json").is_file()
                         and (candidate / "packages").is_dir())), package)
    resolved = path.expanduser().resolve()
    if resolved.is_relative_to(boundary):
        raise ValueError(f"{label} must be outside the checkout")
    return resolved


def load_config(path: Path) -> dict:
    path = require_external(path, "image configuration")
    config = json.loads(path.read_text())
    required = {"region", "source_ami", "subnet_id", "security_group_id",
                "key_name", "ssh_private_key", "ssh_host"}
    missing = required - config.keys()
    if missing:
        raise ValueError(f"Missing image build settings: {', '.join(sorted(missing))}")
    patterns = {"region": r"[a-z]{2}-[a-z]+-\d+", "source_ami": r"ami-[0-9a-f]{8,17}",
                "subnet_id": r"subnet-[0-9a-f]{8,17}", "security_group_id": r"sg-[0-9a-f]{8,17}",
                "key_name": r"[A-Za-z0-9_.@+\-=]{1,255}"}
    for key, pattern in patterns.items():
        if not isinstance(config[key], str) or not re.fullmatch(pattern, config[key]):
            raise ValueError(f"Invalid {key}")
    if config["ssh_host"] not in ("private", "public"):
        raise ValueError("ssh_host must be private or public")
    config.setdefault("instance_type", "t3.xlarge")
    if not re.fullmatch(r"[a-z][a-z0-9]*\.[a-z0-9]+", config["instance_type"]):
        raise ValueError("Invalid instance_type")
    key = Path(config["ssh_private_key"]).expanduser()
    if not key.is_absolute():
        raise ValueError("SSH private key path must be absolute")
    key = key.resolve()
    if not key.is_file():
        raise ValueError("SSH private key path must name an existing file")
    require_external(key, "SSH private key")
    config["ssh_private_key"] = str(key)
    return config


def validate_source(ec2, config: dict) -> dict:
    images = ec2.describe_images(ImageIds=[config["source_ami"]])["Images"]
    if len(images) != 1:
        raise ValueError("Exact source AMI was not found")
    image = images[0]
    if (image.get("OwnerId") != CANONICAL or image.get("State") != "available"
            or image.get("Architecture") != "x86_64"
            or image.get("VirtualizationType") != "hvm"
            or image.get("RootDeviceType") != "ebs"
            or not image.get("Name", "").startswith(SOURCE_NAME)):
        raise ValueError("Source must be an available Canonical Ubuntu 22.04 amd64 server EBS AMI")
    root = image.get("RootDeviceName")
    roots = [mapping for mapping in image.get("BlockDeviceMappings", [])
             if mapping.get("DeviceName") == root and "Ebs" in mapping]
    if len(roots) != 1 or roots[0]["Ebs"].get("VolumeSize", 0) > 60:
        raise ValueError("Source AMI root mapping is missing or exceeds 60 GiB")
    if any("Ebs" in mapping and mapping.get("DeviceName") != root
           for mapping in image.get("BlockDeviceMappings", [])):
        raise ValueError("Source AMI has an unexpected extra EBS volume")
    return image


def tags(state: dict) -> list[dict]:
    return [{"Key": "SWESweepGUIBuilder", "Value": state["owner"]},
            {"Key": "ManagedBy", "Value": "swe-sweep-gui-image-builder"}]


def tagmap(resource: dict) -> dict:
    return {tag["Key"]: tag["Value"] for tag in resource.get("Tags", [])}


def assert_owned(resource: dict, state: dict) -> None:
    if tagmap(resource).get("SWESweepGUIBuilder") != state["owner"]:
        raise ValueError("Refusing to operate on an unowned AWS resource")


def find_instance(ec2, state: dict) -> dict | None:
    if state.get("instance_id"):
        try:
            response = ec2.describe_instances(InstanceIds=[state["instance_id"]])
        except ClientError as exc:
            if exc.response.get("Error", {}).get("Code") == "InvalidInstanceID.NotFound":
                return None
            raise
    else:
        response = ec2.describe_instances(Filters=[
            {"Name": "client-token", "Values": [state["owner"]]},
            {"Name": "tag:SWESweepGUIBuilder", "Values": [state["owner"]]},
        ])
    matches = [item for reservation in response["Reservations"] for item in reservation["Instances"]
               if item["State"]["Name"] not in ("terminated", "shutting-down")]
    if len(matches) > 1:
        raise ValueError("Multiple instances share the build owner")
    if matches:
        assert_owned(matches[0], state)
        if matches[0]["ImageId"] != state["source_ami"]:
            raise ValueError("Builder instance source AMI changed")
        return matches[0]
    return None


def find_image(ec2, state: dict) -> dict | None:
    response = ec2.describe_images(Owners=["self"], Filters=[
        {"Name": "tag:SWESweepGUIBuilder", "Values": [state["owner"]]}])
    images = [image for image in response["Images"] if image.get("State") != "deregistered"]
    if len(images) > 1:
        raise ValueError("Multiple AMIs share the build owner")
    if images:
        assert_owned(images[0], state)
        return images[0]
    return None


def ssh(config: dict, output: Path, host: str, command: str,
        *, payload: bytes | None = None, timeout: int = 120) -> str:
    argv = ["ssh", "-o", "BatchMode=yes", "-o", "ConnectTimeout=15",
            "-o", "StrictHostKeyChecking=accept-new", "-o", f"UserKnownHostsFile={output / 'known_hosts'}",
            "-i", config["ssh_private_key"], "ubuntu@" + host, command]
    done = subprocess.run(argv, input=payload, capture_output=True, timeout=timeout)
    if done.returncode:
        raise RuntimeError(f"Builder SSH command failed ({done.returncode}): "
                           + done.stderr.decode(errors="replace")[-800:])
    return done.stdout.decode(errors="replace")


def wait_ssh(config: dict, output: Path, host: str) -> None:
    for attempt in range(40):
        try:
            if ssh(config, output, host, "id -u", timeout=25).strip() == "1000":
                return
        except (RuntimeError, subprocess.TimeoutExpired):
            pass
        time.sleep(10)
    raise TimeoutError("Builder SSH did not become available")


def probe(config: dict, output: Path, host: str) -> dict:
    command = ("set -eu; . /etc/os-release; printf 'os=%s\\n' \"$VERSION_ID\"; "
               "printf 'kernel=%s\\n' \"$(uname -r)\"; "
               "printf 'root=%s\\n' \"$(findmnt -n -o SOURCE /)\"; "
               "printf 'gnome=%s\\n' \"$(dpkg-query -W -f='${Version}' gnome-shell)\"; "
               "printf 'gdm=%s\\n' \"$(dpkg-query -W -f='${Version}' gdm3)\"; "
               "printf 'xorg=%s\\n' \"$(dpkg-query -W -f='${Version}' xserver-xorg-core)\"; "
               "printf 'pulseaudio=%s\\n' \"$(dpkg-query -W -f='${Version}' pulseaudio)\"; "
               "printf 'root_fstype=%s\\n' \"$(findmnt -n -o FSTYPE /)\"; "
               "test \"$(id -u ubuntu)\" = 1000; "
               "test -f /etc/X11/xorg.conf.d/20-swe-sweep-gui-dummy.conf; "
               "test \"$(systemctl get-default)\" = graphical.target; "
               "! ss -H -lntup 'sport = :5000' | grep -q .")
    data = dict(line.split("=", 1) for line in ssh(config, output, host, command).splitlines()
                if "=" in line)
    if (data.get("os") != "22.04" or data.get("root_fstype") != "ext4"
            or not data.get("root", "").startswith("/dev/")):
        raise ValueError("Provisioned guest OS or root device failed verification")
    return data


def cleanup(ec2, state: dict, *, keep_image: bool) -> None:
    instance = find_instance(ec2, state)
    if instance:
        ec2.terminate_instances(InstanceIds=[instance["InstanceId"]])
        ec2.get_waiter("instance_terminated").wait(InstanceIds=[instance["InstanceId"]])
    if not keep_image:
        image = find_image(ec2, state)
        if image:
            ec2.deregister_image(ImageId=image["ImageId"], DeleteAssociatedSnapshots=True)


def build(ec2, config: dict, output: Path) -> dict:
    require_external(output, "Build output")
    source = validate_source(ec2, config)
    output.mkdir(parents=True, exist_ok=False)
    state = {"owner": "swe-sweep-gui-image-" + uuid4().hex, "source_ami": config["source_ami"],
             "region": config["region"], "created_at": datetime.now(timezone.utc).isoformat(),
             "status": "building"}
    save(output / "state.json", state)
    image_ready = False
    try:
        params = {
            "ImageId": source["ImageId"], "InstanceType": config["instance_type"],
            "MinCount": 1, "MaxCount": 1, "ClientToken": state["owner"],
            "KeyName": config["key_name"], "InstanceInitiatedShutdownBehavior": "stop",
            "UserData": ("#!/bin/bash\nset -eu\n"
                         "systemd-run --unit=swe-sweep-gui-image-expiry --on-active=6h "
                         "/sbin/shutdown -h now\n"),
            "NetworkInterfaces": [{"DeviceIndex": 0, "SubnetId": config["subnet_id"],
                                   "Groups": [config["security_group_id"]],
                                   "AssociatePublicIpAddress": config["ssh_host"] == "public"}],
            "BlockDeviceMappings": [{"DeviceName": source["RootDeviceName"],
                                     "Ebs": {"VolumeSize": 60, "VolumeType": "gp3",
                                             "DeleteOnTermination": True}}],
            "TagSpecifications": [{"ResourceType": kind, "Tags": tags(state)}
                                  for kind in ("instance", "volume")],
        }
        launched = ec2.run_instances(**params)["Instances"]
        if len(launched) != 1:
            raise RuntimeError("RunInstances returned an unexpected builder count")
        state["instance_id"] = launched[0]["InstanceId"]
        save(output / "state.json", state)
        ec2.get_waiter("instance_running").wait(InstanceIds=[state["instance_id"]])
        instance = find_instance(ec2, state)
        if not instance:
            raise RuntimeError("Builder instance disappeared after launch")
        host = instance.get("PrivateIpAddress" if config["ssh_host"] == "private" else "PublicIpAddress")
        if not host:
            raise RuntimeError("Builder instance has no requested SSH address")
        wait_ssh(config, output, host)
        guard = "test \"$(cat /sys/devices/virtual/dmi/id/board_asset_tag)\" = " + state["instance_id"]
        ssh(config, output, host, guard + " && cloud-init status --wait", timeout=600)
        ssh(config, output, host, "sudo -n bash -se -- " + state["instance_id"],
            payload=PROVISION.read_bytes(), timeout=3600)
        observed = probe(config, output, host)
        # Let SSH exit before shutdown; cloud-init will inject a fresh EC2 key on next launch.
        ssh(config, output, host,
            "sudo -n bash -c 'cloud-init clean --logs --seed && "
            "rm -f /home/ubuntu/.ssh/authorized_keys && truncate -s 0 /etc/machine-id && "
            "systemd-run --unit=swe-sweep-gui-image-shutdown --on-active=5s /sbin/shutdown -h now'",
            timeout=120)
        ec2.get_waiter("instance_stopped").wait(InstanceIds=[instance["InstanceId"]])
        name = "swe-sweep-gui-ubuntu2204-xorg-" + state["owner"].split("-")[-1][:16]
        image = ec2.create_image(InstanceId=instance["InstanceId"], Name=name,
                                 Description="SWESweepGUI Ubuntu 22.04 Xorg desktop base",
                                 NoReboot=True,
                                 TagSpecifications=[{"ResourceType": "image", "Tags": tags(state) +
                                                     [{"Key": BASE_TAG, "Value": "ready"}]},
                                                    {"ResourceType": "snapshot", "Tags": tags(state)}])
        state["image_id"] = image["ImageId"]
        save(output / "state.json", state)
        ec2.get_waiter("image_available").wait(ImageIds=[image["ImageId"]])
        image_ready = True
        state["status"] = "image_available"
        save(output / "state.json", state)
        result = {"image_id": image["ImageId"], "source_ami": source["ImageId"],
                  "source_name": source["Name"], "region": config["region"],
                  "root_device_name": source["RootDeviceName"], "observed_guest": observed,
                  "provision_sha256": hashlib.sha256(PROVISION.read_bytes()).hexdigest(),
                  "created_at": datetime.now(timezone.utc).isoformat()}
    finally:
        try:
            cleanup(ec2, state, keep_image=image_ready)
        except Exception:
            state["builder_cleanup"] = "failed"
            save(output / "state.json", state)
            raise
        state["builder_cleanup"] = "complete"
        save(output / "state.json", state)
    save(output / "image.json", result)
    state["status"] = "complete"
    save(output / "state.json", state)
    return result


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", nargs="?", choices=("build", "cleanup"), default="build")
    parser.add_argument("--config", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args(argv)
    config = load_config(args.config)
    output = require_external(args.output, "Build output")
    import boto3
    ec2 = boto3.client("ec2", region_name=config["region"])
    if args.action == "cleanup":
        state = json.loads((output / "state.json").read_text())
        if state["region"] != config["region"] or state["source_ami"] != config["source_ami"]:
            raise ValueError("Cleanup config does not match recorded build")
        keep_image = state.get("status") in ("image_available", "complete")
        cleanup(ec2, state, keep_image=keep_image)
        state["builder_cleanup"] = "complete"
        if not keep_image:
            state["status"] = "failed_cleaned"
        save(output / "state.json", state)
        return 0
    result = build(ec2, config, output)
    print(json.dumps(result, indent=2, sort_keys=True))
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as exc:
        print(f"Image build failed: {exc}", file=sys.stderr)
        sys.exit(1)
