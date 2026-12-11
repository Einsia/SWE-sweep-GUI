#!/usr/bin/env python3
"""Own one fresh native EC2 desktop per SWESweepGUI task session."""
from __future__ import annotations

import argparse
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import shlex
import shutil
import subprocess
import sys
import time
from uuid import uuid4

import boto3
from botocore.config import Config
from botocore.exceptions import ClientError
import requests


ROOT = Path(__file__).resolve().parents[1]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))
from runtime.assets import validate_manual_archive
from runtime.backends import BACKENDS, backend_spec, normalize_backend
APPS = ('authpass',)
ENV_KEYS = {"AWS_PROFILE", "AWS_REGION", "AWS_SUBNET_ID", "AWS_SECURITY_GROUP_ID",
            "AWS_KEY_NAME", "AWS_SSH_PRIVATE_KEY", "AWS_SSH_PUBLIC_KEY_FILE", "AWS_IMAGE_VALIDATION",
            "SWE_GUI_CLIENT_PASSWORD", "AWS_IMAGE_ID", "AWS_SSH_USER", "AWS_SSH_HOST"}
AUTH_PATHS = {"/home/qa/.codex-swe-sweep-gui/auth.json", "/home/qa/.codex/auth.json",
              "/home/qa/.claude-swe-sweep-gui/settings.json"}
MANAGED_BY = "SWE-sweep-GUI"
BUNDLE_TAG = "swe-sweep-gui"
# Leave room for bounded API calls and final ownership checks under the
# controller's 900-second stop/recovery limit.
STOP_OPERATION_SECONDS = 600
STOP_SSH_TIMEOUT_SECONDS = 30
STOP_GUEST_WAIT_SECONDS = 180
STOP_PENDING_WAIT_SECONDS = 120


def utc() -> str:
    return datetime.now(timezone.utc).isoformat()


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def save_new(path: Path, value: object) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("x") as stream:
        json.dump(value, stream, indent=2, sort_keys=True)
        stream.write("\n")


def replace_json(path: Path, value: object) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_name(path.name + ".tmp")
    temporary.write_text(json.dumps(value, indent=2, sort_keys=True) + "\n")
    temporary.replace(path)


def archive_existing(path: Path) -> None:
    if not path.exists():
        return
    stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%S%fZ")
    path.rename(path.with_name(path.name + ".previous-" + stamp))


def load_env(env_file: Path | None) -> dict[str, str]:
    paths = (env_file,) if env_file else ()
    for path in paths:
        if not path or not path.is_file():
            continue
        for raw in path.read_text().splitlines():
            line = raw.strip()
            if line.startswith("export "):
                line = line[7:].strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, literal = line.split("=", 1)
            if key not in ENV_KEYS or key in os.environ:
                continue
            values = shlex.split(literal, comments=True)
            if len(values) != 1:
                raise ValueError(f"Invalid scalar provider setting: {key}")
            os.environ[key] = values[0]
    if env_file and not env_file.is_file():
        raise FileNotFoundError(env_file)
    os.environ.setdefault("AWS_REGION", "us-west-2")
    image_id = os.environ.get("AWS_IMAGE_ID", "")
    if not re.fullmatch(r"ami-[0-9a-f]{8,17}", image_id):
        raise ValueError("AWS_IMAGE_ID must be an EC2 AMI ID")
    if not re.fullmatch(r"[a-z]{2}-[a-z]+-\d+", os.environ["AWS_REGION"]):
        raise ValueError("AWS_REGION must name an AWS region")
    if not (os.environ.get("AWS_KEY_NAME") or os.environ.get("AWS_SSH_PUBLIC_KEY_FILE")):
        raise ValueError("AWS_KEY_NAME or AWS_SSH_PUBLIC_KEY_FILE is required for direct SSH bootstrap")
    image_validation = os.environ.get("AWS_IMAGE_VALIDATION", "tag")
    if image_validation not in ("tag", "guest"):
        raise ValueError("AWS_IMAGE_VALIDATION must be tag or guest")
    ssh_user = os.environ.get("AWS_SSH_USER", "ubuntu")
    if not re.fullmatch(r"[a-z_][a-z0-9_-]{0,31}", ssh_user):
        raise ValueError("AWS_SSH_USER must be a Linux account name")
    ssh_host = os.environ.get("AWS_SSH_HOST", "private")
    if ssh_host not in ("private", "public"):
        raise ValueError("AWS_SSH_HOST must be private or public")
    for key in ("AWS_SUBNET_ID", "AWS_SECURITY_GROUP_ID", "AWS_SSH_PRIVATE_KEY"):
        if not os.environ.get(key):
            raise ValueError(f"Missing provider setting {key}; pass --env-file or set environment")
    key_path = Path(os.environ["AWS_SSH_PRIVATE_KEY"]).expanduser()
    if not key_path.is_file():
        raise FileNotFoundError("Configured SSH private key is missing")
    return {"region": os.environ["AWS_REGION"], "image_id": image_id,
            "bootstrap_mode": "direct_ssh",
            "image_validation": image_validation,
            "ssh_user": ssh_user,
            "ssh_host": ssh_host,
            "config_source": str(env_file) if env_file else "existing host configuration"}


def ec2_client():
    return boto3.client("ec2", region_name=os.environ["AWS_REGION"],
                        config=Config(connect_timeout=5, read_timeout=15,
                                      retries={"mode": "standard", "total_max_attempts": 2}))


def cloud_preflight(ec2, info: dict) -> dict:
    image_id = info["image_id"]
    images = ec2.describe_images(ImageIds=[image_id])["Images"]
    if len(images) != 1:
        raise ValueError("Configured AMI is unavailable to this account")
    image = images[0]
    if (image.get("State") != "available" or image.get("Architecture") != "x86_64" or
            image.get("VirtualizationType") != "hvm" or image.get("RootDeviceType") != "ebs" or
            image.get("RootDeviceName") != "/dev/sda1"):
        raise ValueError("AMI is not an available x86_64 EBS desktop with the expected root mapping")
    if (info.get("image_validation", "tag") == "tag"
            and tag_values(image).get("SWESweepGUIBaseCompatible") != "ready"):
        raise ValueError("AMI lacks SWESweepGUIBaseCompatible=ready build marker")
    subnet = ec2.describe_subnets(SubnetIds=[os.environ["AWS_SUBNET_ID"]])["Subnets"][0]
    group = ec2.describe_security_groups(GroupIds=[os.environ["AWS_SECURITY_GROUP_ID"]])["SecurityGroups"][0]
    if subnet.get("State") != "available" or subnet.get("AvailableIpAddressCount", 0) < 1:
        raise ValueError("Configured subnet is unavailable or has no free IPv4 addresses")
    if subnet["VpcId"] != group["VpcId"]:
        raise ValueError("Subnet and security group are in different VPCs")
    if os.environ.get("AWS_KEY_NAME"):
        keys = ec2.describe_key_pairs(KeyNames=[os.environ["AWS_KEY_NAME"]])["KeyPairs"]
        if len(keys) != 1:
            raise ValueError("Configured EC2 SSH key pair is unavailable")
    return {"image_id": image_id, "image_state": image["State"],
            "subnet_id": subnet["SubnetId"], "security_group_id": group["GroupId"],
            "key_pair_checked": bool(os.environ.get("AWS_KEY_NAME")),
            "image_validation": info.get("image_validation", "tag"),
            "guest_validation_pending": info.get("image_validation", "tag") == "guest",
            "cloud_mutation": False, "checked_at": utc()}


def configured_public_key(settings: dict | None = None) -> str | None:
    """Return one public key only after matching it to the configured private key."""
    settings = os.environ if settings is None else settings
    public_file = settings.get("AWS_SSH_PUBLIC_KEY_FILE")
    if not public_file:
        return None
    lines = [line.strip() for line in Path(public_file).expanduser().read_text().splitlines()
             if line.strip()]
    fields = lines[0].split() if len(lines) == 1 else []
    if (len(fields) < 2 or not fields[0].startswith(("ssh-", "ecdsa-"))
            or not re.fullmatch(r"[A-Za-z0-9+/]+={0,2}", fields[1])):
        raise ValueError("AWS_SSH_PUBLIC_KEY_FILE must contain exactly one OpenSSH public key")
    private_file = settings.get("AWS_SSH_PRIVATE_KEY")
    if not private_file:
        raise ValueError("SSH public-key bootstrap requires a matching private key")
    done = subprocess.run(["ssh-keygen", "-y", "-P", "", "-f", str(Path(private_file).expanduser())],
                          capture_output=True, timeout=15)
    if done.returncode or done.stdout.decode().split()[:2] != fields[:2]:
        raise ValueError("SSH public key does not match the configured private key")
    return " ".join(fields[:2])


def public_key_digest(key: str | None) -> str | None:
    return hashlib.sha256(key.encode()).hexdigest() if key else None


def instance_user_data(identity: dict) -> str:
    key = configured_public_key()
    if public_key_digest(key) != identity.get("ssh_public_key_sha256"):
        raise ValueError("SSH public key differs from this session identity")
    script = "#!/bin/bash\nset -eu\nsystemd-run --unit=swe-sweep-gui-expiry --on-active=36h /sbin/shutdown -h now\n"
    if key:
        user = identity["ssh_user"]
        if not re.fullmatch(r"[a-z_][a-z0-9_-]{0,31}", user):
            raise ValueError("Invalid SSH bootstrap account")
        script += (
            "ssh_user=" + shlex.quote(user) + "\n"
            'test "$(id -u "$ssh_user")" = 1000\n'
            'ssh_home="$(getent passwd "$ssh_user" | cut -d: -f6)"\n'
            'test -n "$ssh_home" && test -d "$ssh_home"\n'
            'test ! -L "$ssh_home/.ssh" && test ! -L "$ssh_home/.ssh/authorized_keys"\n'
            'install -d -m 0700 -o "$ssh_user" -g "$(id -gn "$ssh_user")" "$ssh_home/.ssh"\n'
            'touch "$ssh_home/.ssh/authorized_keys"\n'
            'chown "$ssh_user:$(id -gn "$ssh_user")" "$ssh_home/.ssh/authorized_keys"\n'
            'chmod 0600 "$ssh_home/.ssh/authorized_keys"\n'
            "grep -Fqx -- " + shlex.quote(key) + ' "$ssh_home/.ssh/authorized_keys" || '
            "printf '%s\\n' " + shlex.quote(key) + ' >> "$ssh_home/.ssh/authorized_keys"\n'
        )
    return script


def local_preflight() -> dict:
    missing = [name for name in ("ssh", "scp", "ssh-keygen", "openssl", "bash")
               if shutil.which(name) is None]
    if missing:
        raise ValueError("Missing control-host tools: " + ", ".join(missing))
    key = os.environ["AWS_SSH_PRIVATE_KEY"]
    result = subprocess.run(["ssh-keygen", "-y", "-P", "", "-f", key],
                            capture_output=True, timeout=15)
    if result.returncode or not result.stdout.startswith((b"ssh-", b"ecdsa-")):
        raise ValueError("Configured SSH private key cannot be used noninteractively")
    public_key = configured_public_key()
    return {"host_tools_checked": True, "ssh_key_checked": True,
            "ssh_public_key_sha256": public_key_digest(public_key)}


def bundle_files(app: str) -> dict[str, Path]:
    if app not in APPS:
        raise ValueError("Unknown app")
    app_dir = ROOT / "tasks" / app / "software"
    config = json.loads((app_dir / "app.json").read_text())
    expected = {"app": app, "entrypoint": f"/opt/swe-gui/bin/{app}",
                "install_script": "install.sh", "launcher_script": "launcher.sh",
                "manuals_archive": "manuals.tar.gz"}
    if any(config.get(key) != value for key, value in expected.items()):
        raise ValueError(f"Invalid tasks/{app}/software/app.json interface")
    if not (app_dir / "install.sh").is_file():
        raise FileNotFoundError(app_dir / "install.sh")
    paths = {name: app_dir / name for name in ("app.json", "install.sh", "launcher.sh", "manuals.tar.gz")}
    for guest_name, source_name in (("system.md", "system.md"), ("user.txt", "instruction.md"),
                                    ("report_template.html", "report_template.html")):
        paths["task/" + guest_name] = ROOT / "tasks" / app / source_name
    paths["task/test.sh"] = ROOT / "tasks" / app / "tests" / "test.sh"
    paths["task/validate_report.py"] = ROOT / "runtime" / "acceptance.py"
    for label, path in paths.items():
        if not path.is_file() or path.is_symlink():
            raise FileNotFoundError(f"Missing or linked bundle file {label}: {path}")
    validate_manual_archive(paths["manuals.tar.gz"])
    return paths


def manifest(app: str) -> dict[str, dict[str, str | int]]:
    bundle_files(app)
    result = {}
    for base in (ROOT / "tasks" / app / "software",):
        for path in sorted(base.rglob("*")):
            if path.is_symlink():
                raise ValueError(f"Bundle symlink is not allowed: {path}")
            if path.is_file():
                result[path.relative_to(ROOT).as_posix()] = {"sha256": sha256(path), "bytes": path.stat().st_size}
    for name in ("system.md", "instruction.md", "report_template.html"):
        path = ROOT / "tasks" / app / name
        result[path.relative_to(ROOT).as_posix()] = {"sha256": sha256(path), "bytes": path.stat().st_size}
    for path in (ROOT / "tasks" / app / "tests" / "test.sh",
                 ROOT / "runtime" / "acceptance.py"):
        result[path.relative_to(ROOT).as_posix()] = {"sha256": sha256(path), "bytes": path.stat().st_size}
    return result


def session_path(raw: Path) -> Path:
    path = raw.expanduser().absolute()
    if not re.fullmatch(r"[a-zA-Z0-9][a-zA-Z0-9._-]{2,95}", path.name):
        raise ValueError("Session directory needs a stable safe basename")
    if path.is_symlink():
        raise ValueError("Session path must not be a symlink")
    return path


def identity_for_stage(session: Path, app: str, owner: str | None) -> dict:
    path = session / "identity.json"
    if path.exists():
        identity = json.loads(path.read_text())
        if identity["app"] != app or (owner and identity["owner"] != owner):
            raise ValueError("Existing session identity differs")
        if (identity["image_id"] != os.environ["AWS_IMAGE_ID"] or
                identity["region"] != os.environ["AWS_REGION"] or
                identity.get("ssh_user", "ubuntu") !=
                os.environ.get("AWS_SSH_USER", "ubuntu") or
                identity.get("ssh_host", "private") != os.environ.get("AWS_SSH_HOST", "private")):
            raise ValueError("Configured AMI or region differs from this session identity")
        if (identity.get("image_validation", "tag") != os.environ.get("AWS_IMAGE_VALIDATION", "tag")
                or identity.get("ssh_public_key_sha256") != public_key_digest(configured_public_key())):
            raise ValueError("Image validation or SSH public key differs from this session identity")
        return identity
    if (session / "cleanup.json").exists():
        raise ValueError("Completed session cannot be staged again")
    owner = owner or ("swe-sweep-gui-" + uuid4().hex)
    if not re.fullmatch(r"swe-sweep-gui-[a-z0-9-]{8,80}", owner):
        raise ValueError("Owner must identify this SWESweepGUI generation")
    image_id = os.environ["AWS_IMAGE_ID"]
    identity = {"app": app, "owner": owner, "session_id": uuid4().hex,
                "session_dir": str(session), "created_at": utc(), "image_id": image_id,
                "region": os.environ["AWS_REGION"],
                "bootstrap_mode": "direct_ssh",
                "image_validation": os.environ.get("AWS_IMAGE_VALIDATION", "tag"),
                "ssh_public_key_sha256": public_key_digest(configured_public_key()),
                "ssh_user": os.environ.get("AWS_SSH_USER", "ubuntu"),
                "ssh_host": os.environ.get("AWS_SSH_HOST", "private")}
    save_new(path, identity)
    return identity


def token(identity: dict) -> str:
    encoded = (identity["owner"] + ":" + identity["session_id"] + ":" + identity["app"]).encode()
    return "swe-sweep-gui-" + hashlib.sha256(encoded).hexdigest()[:40]


def tag_values(instance: dict) -> dict[str, str]:
    return {item["Key"]: item["Value"] for item in instance.get("Tags", [])}


def check_instance(instance: dict, identity: dict) -> None:
    tags = tag_values(instance)
    expected = {"TaskOwner": identity["owner"], "TaskApp": identity["app"],
                "TaskSession": identity["session_id"], "ManagedBy": MANAGED_BY,
                "SWESweepGUIBundle": BUNDLE_TAG}
    if instance["ImageId"] != identity["image_id"] or any(tags.get(key) != value for key, value in expected.items()):
        raise ValueError("EC2 instance does not match this new session's AMI and ownership tags")


def describe_instance(ec2, identity: dict, instance_id: str) -> dict:
    instance = ec2.describe_instances(InstanceIds=[instance_id])["Reservations"][0]["Instances"][0]
    check_instance(instance, identity)
    return instance


def recover_instance(ec2, identity: dict) -> dict | None:
    response = ec2.describe_instances(Filters=[
        {"Name": "client-token", "Values": [token(identity)]},
        {"Name": "tag:TaskOwner", "Values": [identity["owner"]]},
        {"Name": "tag:TaskSession", "Values": [identity["session_id"]]},
        {"Name": "tag:TaskApp", "Values": [identity["app"]]},
    ])
    matches = [item for reservation in response["Reservations"] for item in reservation["Instances"]]
    if len(matches) > 1:
        raise ValueError("Multiple instances match one session token")
    if matches:
        check_instance(matches[0], identity)
        if matches[0]["State"]["Name"] in ("terminated", "shutting-down"):
            raise ValueError("Session instance already terminated; create a new session")
        return matches[0]
    return None


def instance_params(identity: dict) -> dict:
    tags = [{"Key": "ManagedBy", "Value": MANAGED_BY},
            {"Key": "SWESweepGUIBundle", "Value": BUNDLE_TAG},
            {"Key": "Name", "Value": identity["owner"] + "-" + identity["app"]},
            {"Key": "TaskOwner", "Value": identity["owner"]},
            {"Key": "TaskApp", "Value": identity["app"]},
            {"Key": "TaskSession", "Value": identity["session_id"]}]
    params = {
        "ImageId": identity["image_id"], "InstanceType": "t3.2xlarge", "MinCount": 1, "MaxCount": 1,
        "ClientToken": token(identity), "EbsOptimized": True,
        "InstanceInitiatedShutdownBehavior": "stop",
        "UserData": instance_user_data(identity),
        "NetworkInterfaces": [{"SubnetId": os.environ["AWS_SUBNET_ID"], "AssociatePublicIpAddress": True,
                               "DeviceIndex": 0, "Groups": [os.environ["AWS_SECURITY_GROUP_ID"]]}],
        "BlockDeviceMappings": [
            {"DeviceName": "/dev/sda1", "Ebs": {"VolumeSize": 60, "VolumeType": "gp3", "DeleteOnTermination": True}},
            {"DeviceName": "/dev/sdf", "Ebs": {"VolumeSize": 80, "VolumeType": "gp3", "DeleteOnTermination": True}},
        ],
        "TagSpecifications": [{"ResourceType": kind, "Tags": tags} for kind in ("instance", "volume")],
    }
    if os.environ.get("AWS_KEY_NAME"):
        params["KeyName"] = os.environ["AWS_KEY_NAME"]
    return params


def run_instance(ec2, identity: dict) -> dict:
    if (Path(identity["session_dir"]) / "cleanup.json").exists():
        raise ValueError("Completed session cannot launch an instance")
    existing = recover_instance(ec2, identity)
    if existing:
        return existing
    return ec2.run_instances(**instance_params(identity))["Instances"][0]


def dry_run_instance(ec2, identity: dict) -> dict:
    try:
        ec2.run_instances(DryRun=True, **instance_params(identity))
    except ClientError as exc:
        code = exc.response["Error"]["Code"]
        if code != "DryRunOperation":
            raise RuntimeError(f"RunInstances DryRun was not authorized: {code}") from None
        return {"session": identity["session_dir"], "app": identity["app"],
                "image_id": identity["image_id"], "region": identity["region"], "authorized": True,
                "dry_run": True, "created_instance": False, "checked_at": utc()}
    raise RuntimeError("RunInstances DryRun unexpectedly returned success without DryRunOperation")


def binding_from_instance(identity: dict, instance: dict) -> dict:
    mappings = {item["DeviceName"]: item["Ebs"]["VolumeId"] for item in instance.get("BlockDeviceMappings", [])}
    if set(mappings) != {"/dev/sda1", "/dev/sdf"}:
        raise ValueError("Expected exactly this session's root and data EBS volumes")
    return {**identity, "instance_id": instance["InstanceId"], "state": instance["State"]["Name"],
            "private_ip": instance.get("PrivateIpAddress"), "public_ip": instance.get("PublicIpAddress"),
            "volume_ids": mappings, "checked_at": utc()}


def ssh_address(record: dict) -> str:
    address = record.get("public_ip") if record.get("ssh_host", "private") == "public" else record.get("private_ip")
    if not address:
        raise ValueError("Configured SSH address is unavailable on the session instance")
    return address


def verify_volumes(ec2, record: dict) -> list[dict]:
    volume_ids = record["volume_ids"]
    if set(volume_ids) != {"/dev/sda1", "/dev/sdf"}:
        raise ValueError("Session volume mapping is incomplete")
    response = ec2.describe_volumes(VolumeIds=list(volume_ids.values()))
    found = {volume["VolumeId"]: volume for volume in response["Volumes"]}
    if set(found) != set(volume_ids.values()):
        raise ValueError("Session volume set changed")
    result = []
    for device, volume_id in volume_ids.items():
        volume = found[volume_id]
        tags = tag_values(volume)
        if any(tags.get(key) != record[value] for key, value in (("TaskOwner", "owner"), ("TaskApp", "app"), ("TaskSession", "session_id"))):
            raise ValueError("EBS volume ownership changed")
        attachments = volume.get("Attachments", [])
        if not any(item.get("InstanceId") == record["instance_id"] and
                   item.get("Device") == device and item.get("State") == "attached"
                   for item in attachments):
            raise ValueError("EBS volume is not attached to its original instance and device")
        result.append({"device": device, "volume_id": volume_id, "state": volume["State"]})
    return result


def load_binding(session: Path, ec2, *, running: bool = False) -> tuple[dict, dict]:
    record = json.loads((session / "fleet.json").read_text())
    identity = json.loads((session / "identity.json").read_text())
    if any(record.get(key) != identity.get(key) for key in ("owner", "app", "session_id", "image_id", "region")):
        raise ValueError("Local fleet binding does not match session identity")
    instance = describe_instance(ec2, identity, record["instance_id"])
    if instance["State"]["Name"] == "running" and instance.get("PrivateIpAddress") != record["private_ip"]:
        raise ValueError("Instance private IP changed; refresh this session binding explicitly")
    if (instance["State"]["Name"] == "running" and record.get("ssh_host") == "public" and
            instance.get("PublicIpAddress") != record.get("public_ip")):
        raise ValueError("Instance public IP changed; refresh this session binding explicitly")
    mappings = {item["DeviceName"]: item["Ebs"]["VolumeId"] for item in instance.get("BlockDeviceMappings", [])}
    if instance["State"]["Name"] not in ("terminated", "shutting-down") and mappings != record["volume_ids"]:
        raise ValueError("EC2 EBS mappings changed")
    if running and instance["State"]["Name"] != "running":
        raise ValueError("Session instance is not running; explicit resume is required")
    if instance["State"]["Name"] not in ("terminated", "shutting-down"):
        verify_volumes(ec2, record)
    return record, instance


BOOTSTRAP_SCRIPT = r'''import json,os,pathlib,sys
expected,key=sys.argv[1:]
assert pathlib.Path('/sys/devices/virtual/dmi/id/board_asset_tag').read_text().strip()==expected
assert os.getuid()==1000
home=pathlib.Path.home(); ssh=home/'.ssh'; ssh.mkdir(mode=0o700,exist_ok=True); ssh.chmod(0o700)
authorized=ssh/'authorized_keys'; previous=authorized.read_text() if authorized.exists() else ''
if key not in previous.splitlines(): authorized.write_text(previous.rstrip()+'\n'+key+'\n')
authorized.chmod(0o600)
print(json.dumps({'instance_id':expected,'public_key_installed':True,'uid':os.getuid()}))
'''


def bootstrap(record: dict) -> dict:
    if record.get("bootstrap_mode") == "direct_ssh":
        user = record["ssh_user"]
        argv = ["ssh", *ssh_options(Path(record["session_dir"])), user + "@" + ssh_address(record)]
        identity_check = ("test \"$(cat /sys/devices/virtual/dmi/id/board_asset_tag)\" = " +
                          shlex.quote(record["instance_id"]) + " || exit 125; "
                          "test \"$(id -u)\" = 1000 && sudo -n true || exit 126")
        deadline = time.monotonic() + 600
        while True:
            remaining = deadline - time.monotonic()
            if remaining <= 0:
                raise TimeoutError("SSH bootstrap did not become available within 600 seconds")
            try:
                done = subprocess.run([*argv, identity_check], capture_output=True,
                                      timeout=min(30, remaining))
                if done.returncode == 0:
                    break
                if done.returncode != 255:
                    raise RuntimeError("SSH bootstrap instance identity, account or sudo check failed")
            except subprocess.TimeoutExpired:
                pass
            remaining = deadline - time.monotonic()
            if remaining <= 0:
                raise TimeoutError("SSH bootstrap did not become available within 600 seconds")
            time.sleep(min(10, remaining))
        # EC2 running and an open SSH port do not establish completed cloud-init.
        command = identity_check + "; sudo -n cloud-init status --wait"
        done = subprocess.run([*argv, command], capture_output=True, timeout=600)
        if done.returncode:
            raise RuntimeError("Cloud-init did not complete successfully on the session instance")
        guest_validated = False
        if record.get("image_validation", "tag") == "guest":
            command = (identity_check + "; sudo -n bash -ec " + shlex.quote(
                '. /etc/os-release; test "$ID" = ubuntu; test "$VERSION_ID" = 22.04; '
                'test "$(uname -m)" = x86_64; test "$(findmnt -n -o FSTYPE /)" = ext4; '
                'readlink -f "$(findmnt -n -o SOURCE /)" | grep -Eq "^/dev/nvme[0-9]+n[0-9]+p[0-9]+$"; '
                'test ! -e /opt/swe-gui; test ! -e /home/qa; if getent passwd qa >/dev/null; then exit 1; fi; '
                'for package in gdm3 gnome-session gnome-shell xserver-xorg-core '
                'xserver-xorg-video-dummy dbus-user-session policykit-1 pulseaudio; do '
                'test "$(dpkg-query -W -f=\'${Status}\' "$package")" = "install ok installed"; done; '
                'test "$(systemctl get-default)" = graphical.target; '
                'test -x /usr/bin/Xorg; test -x /usr/sbin/gdm3; '
                'locale -a | grep -qi "^en_US.utf8$"; '
                'if ss -H -lntup "sport = :5000" | grep -q .; then exit 1; fi'
            ))
            done = subprocess.run([*argv, command], capture_output=True, timeout=60)
            if done.returncode:
                raise RuntimeError("Guest AMI compatibility validation failed before task installation")
            guest_validated = True
        return {"instance_id": record["instance_id"], "direct_ssh_verified": True,
                "ssh_user": user, "uid": 1000, "cloud_init_complete": True,
                "image_validation": record.get("image_validation", "tag"),
                "guest_compatibility_verified": guest_validated,
                "ssh_public_key_sha256": record.get("ssh_public_key_sha256")}
    key = subprocess.check_output(["ssh-keygen", "-y", "-f", os.environ["AWS_SSH_PRIVATE_KEY"]],
                                  text=True).strip()
    with requests.Session() as http:
        http.trust_env = False
        for attempt in range(12):
            try:
                response = http.post(f"http://{ssh_address(record)}:5000/setup/execute",
                                     json={"command": ["python3", "-c", BOOTSTRAP_SCRIPT, record["instance_id"], key],
                                           "shell": False}, timeout=30)
                response.raise_for_status()
                body = response.json()
                if body.get("returncode") != 0:
                    raise RuntimeError("AMI SSH bootstrap command failed")
                result = json.loads(body["output"])
                if result.get("instance_id") != record["instance_id"] or result.get("public_key_installed") is not True:
                    raise ValueError("AMI SSH bootstrap identity mismatch")
                return result
            except (requests.RequestException, ConnectionError):
                if attempt == 11:
                    raise
                time.sleep(10)
    raise RuntimeError("AMI SSH bootstrap did not respond")


def ssh_options(session: Path) -> list[str]:
    return ["-o", "BatchMode=yes", "-o", "ConnectTimeout=20",
            "-o", "StrictHostKeyChecking=accept-new",
            "-o", f"UserKnownHostsFile={session / 'known_hosts'}",
            "-i", os.environ["AWS_SSH_PRIVATE_KEY"]]


def guarded_command(record: dict, command: str, user: str) -> str:
    guard = "test \"$(cat /sys/devices/virtual/dmi/id/board_asset_tag)\" = " + shlex.quote(record["instance_id"])
    if user == "user":
        return guard + " || exit 125; bash -lc " + shlex.quote(command)
    if user == "root":
        inner = guard + " || exit 125; bash -lc " + shlex.quote(command)
    elif user == "qa":
        qa_env = ["DISPLAY=:0", "XAUTHORITY=/run/user/1001/gdm/Xauthority",
                  "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1001/bus",
                  "XDG_RUNTIME_DIR=/run/user/1001", "HOME=/home/qa",
                  "PULSE_SERVER=unix:/run/user/1001/pulse/native", "TMPDIR=/opt/swe-gui/tmp"]
        inner = guard + " || exit 125; runuser -u qa -- env " + " ".join(shlex.quote(value) for value in qa_env)
        inner += " bash -lc " + shlex.quote(command)
    else:
        raise ValueError("Guest command user must be qa, root, or user")
    sudo = "sudo -n" if record.get("bootstrap_mode") == "direct_ssh" else "sudo -S -p ''"
    return sudo + " bash -lc " + shlex.quote(inner)


def sudo_password(session: Path) -> str:
    private = session / "private-network"
    path = private / "admin-password"
    if private.is_symlink() or path.is_symlink():
        raise ValueError("Session admin password path must not be a symlink")
    if path.is_file():
        if private.stat().st_mode & 0o077 or path.stat().st_mode & 0o077:
            raise ValueError("Session admin password permissions are too broad")
        password = path.read_text().strip()
    else:
        password = os.environ.get("SWE_GUI_CLIENT_PASSWORD", "")
    if not password or "\n" in password or "\r" in password:
        raise ValueError("Explicit session or environment administrator password is required")
    return password


def remote_exec(record: dict, session: Path, command: str, *, user: str = "root",
                timeout: int = 1200, check: bool = True) -> subprocess.CompletedProcess:
    remote = guarded_command(record, command, user)
    payload = None if user == "user" or record.get("bootstrap_mode") == "direct_ssh" else (sudo_password(session) + "\n").encode()
    done = subprocess.run(["ssh", *ssh_options(session), record.get("ssh_user", "user") + "@" + ssh_address(record), remote],
                          input=payload, capture_output=True, timeout=timeout)
    if done.returncode in (125, 255):
        raise RuntimeError(f"Guest transport or identity check failed ({done.returncode}): {done.stderr.decode(errors='replace')[-1200:]}")
    if check and done.returncode:
        raise RuntimeError(f"Guest {user} command failed ({done.returncode}): {done.stderr.decode(errors='replace')[-1200:]}")
    return done


def remote_exec_logged(record: dict, session: Path, command: str, log_name: str, *,
                       timeout: int = 7200) -> None:
    if timeout <= 60:
        raise ValueError("Logged guest command timeout must exceed 60 seconds")
    bounded = "timeout --signal=TERM --kill-after=30s " + str(timeout - 45) + "s bash -lc " + shlex.quote(command)
    remote = guarded_command(record, bounded, "root")
    payload = None if record.get("bootstrap_mode") == "direct_ssh" else (sudo_password(session) + "\n").encode()
    stdout_path = session / (log_name + ".stdout.log")
    stderr_path = session / (log_name + ".stderr.log")
    archive_existing(stdout_path)
    archive_existing(stderr_path)
    with stdout_path.open("wb") as out, stderr_path.open("wb") as err:
        process = subprocess.Popen(["ssh", *ssh_options(session), record.get("ssh_user", "user") + "@" + ssh_address(record), remote],
                                   stdin=subprocess.PIPE, stdout=out, stderr=err, start_new_session=True)
        try:
            process.communicate(input=payload, timeout=timeout)
        except subprocess.TimeoutExpired:
            process.kill()
            process.wait()
            raise TimeoutError(f"Guest {log_name} exceeded {timeout}s; inspect retained logs")
    if process.returncode:
        tail = stderr_path.read_text(errors="replace")[-1200:]
        raise RuntimeError(f"Guest {log_name} failed ({process.returncode}): {tail}")


def guest_path(raw: str, *, allow_opt: bool = True) -> str:
    path = PurePosixPath(raw)
    if not path.is_absolute() or ".." in path.parts:
        raise ValueError("Guest transfer path must be absolute and normalized")
    text = str(path)
    if text.startswith("/home/qa/") or (allow_opt and text.startswith("/opt/swe-gui/")):
        return text
    raise ValueError("Guest transfer path is outside the allowed QA namespace")


def guest_parent_command(target: str) -> str:
    parent = PurePosixPath(target).parent
    if not target.startswith("/home/qa/"):
        return "install -d -o root -g root -m 0755 " + shlex.quote(str(parent))
    relative = parent.relative_to("/home/qa")
    paths = ["/home/qa"]
    current = PurePosixPath("/home/qa")
    for part in relative.parts:
        current /= part
        paths.append(str(current))
    return "install -d -o qa -g qa -m 0700 " + " ".join(shlex.quote(path) for path in paths)


def scp(session: Path, record: dict, source: str, target: str, *, recursive: bool = False,
        timeout: int = 1200) -> None:
    args = ["scp", *ssh_options(session)]
    if recursive:
        args.append("-r")
    done = subprocess.run([*args, source, target], capture_output=True, timeout=timeout)
    if done.returncode:
        raise RuntimeError(f"SCP failed ({done.returncode}): {done.stderr.decode(errors='replace')[-1200:]}")


def upload_to_user(record: dict, session: Path, source: Path, *, recursive: bool = False,
                   timeout: int = 1200) -> str:
    if source.is_symlink() or not source.exists():
        raise FileNotFoundError(source)
    if recursive:
        if not source.is_dir():
            raise NotADirectoryError(source)
        if any(path.is_symlink() for path in source.rglob("*")):
            raise ValueError("Directory upload cannot contain symlinks")
    elif not source.is_file():
        raise ValueError("Upload source must be a regular file")
    temporary = "/home/" + record.get("ssh_user", "user") + "/.swe-sweep-gui-transfer-" + uuid4().hex
    scp(session, record, str(source), record.get("ssh_user", "user") + "@" + ssh_address(record) + ":" + temporary,
        recursive=recursive, timeout=timeout)
    return temporary


def upload_file(record: dict, session: Path, source: Path, target: str, *, secret: bool = False) -> None:
    target = guest_path(target)
    if secret and target not in AUTH_PATHS:
        raise ValueError("Secret upload is restricted to the qa Codex auth path")
    temporary = upload_to_user(record, session, source)
    qa_owned = target.startswith("/home/qa/")
    owner = "qa" if qa_owned else "root"
    mode = "0600" if secret else "0644"
    script = (guest_parent_command(target) +
              f" && install -o {owner} -g {owner} -m {mode} {shlex.quote(temporary)} {shlex.quote(target)}"
              f" && rm -f -- {shlex.quote(temporary)}")
    remote_exec(record, session, script)


def upload_dir(record: dict, session: Path, source: Path, target: str) -> None:
    """Deploy public root-owned or private qa-owned files; upload credentials with upload_file(secret=True)."""
    target = guest_path(target)
    temporary = upload_to_user(record, session, source, recursive=True, timeout=2400)
    qa_owned = target.startswith("/home/qa/")
    owner = "qa" if qa_owned else "root"
    mode = "0700" if qa_owned else "0755"
    permissions = "u+rwX,go-rwx" if qa_owned else "u+rwX,go+rX,go-w"
    script = (guest_parent_command(target) +
              f" && install -d -o {owner} -g {owner} -m {mode} {shlex.quote(target)}"
              f" && cp -a {shlex.quote(temporary)}/. {shlex.quote(target)}/"
              f" && chown -R {owner}:{owner} {shlex.quote(target)}"
              f" && chmod -R {permissions} -- {shlex.quote(target)}"
              f" && rm -rf -- {shlex.quote(temporary)}")
    remote_exec(record, session, script, timeout=2400)


def download_file(record: dict, session: Path, source: str, target: Path) -> None:
    source = guest_path(source)
    temporary = "/home/" + record.get("ssh_user", "user") + "/.swe-sweep-gui-transfer-" + uuid4().hex
    admin = record.get("ssh_user", "user")
    command = (f"test -f {shlex.quote(source)} && test ! -L {shlex.quote(source)}"
               f" && install -o {admin} -g {admin} -m 0600 {shlex.quote(source)} {shlex.quote(temporary)}")
    remote_exec(record, session, command)
    target.parent.mkdir(parents=True, exist_ok=True)
    try:
        scp(session, record, admin + "@" + ssh_address(record) + ":" + temporary, str(target))
    finally:
        remote_exec(record, session, "rm -f -- " + shlex.quote(temporary), user="user")


def download_dir(record: dict, session: Path, source: str, target: Path) -> None:
    source = guest_path(source)
    if target.exists():
        raise FileExistsError(target)
    temporary = "/home/" + record.get("ssh_user", "user") + "/.swe-sweep-gui-transfer-" + uuid4().hex
    admin = record.get("ssh_user", "user")
    command = (f"test -d {shlex.quote(source)} && test ! -L {shlex.quote(source)}"
               f" && cp -a {shlex.quote(source)} {shlex.quote(temporary)}"
               f" && chown -R {admin}:{admin} {shlex.quote(temporary)}")
    remote_exec(record, session, command)
    target.parent.mkdir(parents=True, exist_ok=True)
    try:
        scp(session, record, admin + "@" + ssh_address(record) + ":" + temporary, str(target), recursive=True)
    finally:
        remote_exec(record, session, "rm -rf -- " + shlex.quote(temporary), user="user")


def cloud_status(ec2, session: Path) -> dict:
    record = json.loads((session / "fleet.json").read_text())
    identity = json.loads((session / "identity.json").read_text())
    if any(record.get(key) != identity.get(key) for key in ("owner", "app", "session_id", "image_id", "region")):
        raise ValueError("Session identity and fleet binding disagree")
    try:
        instance = describe_instance(ec2, identity, record["instance_id"])
        state = instance["State"]["Name"]
        if state not in ("terminated", "shutting-down"):
            mappings = {item["DeviceName"]: item["Ebs"]["VolumeId"] for item in instance.get("BlockDeviceMappings", [])}
            if mappings != record["volume_ids"]:
                raise ValueError("EC2 volume mapping differs from session record")
    except ClientError as exc:
        if exc.response["Error"]["Code"] != "InvalidInstanceID.NotFound":
            raise
        state = "not_found"
    volumes = []
    for device, volume_id in record["volume_ids"].items():
        try:
            volume = ec2.describe_volumes(VolumeIds=[volume_id])["Volumes"][0]
            tags = tag_values(volume)
            if any(tags.get(key) != record[value] for key, value in (("TaskOwner", "owner"), ("TaskApp", "app"), ("TaskSession", "session_id"))):
                raise ValueError("Session volume ownership mismatch")
            volume_state = volume["State"]
        except ClientError as exc:
            if exc.response["Error"]["Code"] != "InvalidVolume.NotFound":
                raise
            volume_state = "not_found"
        volumes.append({"device": device, "volume_id": volume_id, "state": volume_state})
    status = {"session": str(session), "instance_id": record["instance_id"],
              "app": record["app"], "owner": record["owner"],
              "instance_state": state, "volumes": volumes, "checked_at": utc()}
    replace_json(session / "status.json", status)
    return status


def stage(ec2, session: Path, app: str, owner: str | None) -> dict:
    local_preflight()
    cloud_preflight(ec2, load_env(None))
    files = bundle_files(app)
    content = manifest(app)
    session.mkdir(parents=True, exist_ok=True)
    identity = identity_for_stage(session, app, owner)
    manifest_path = session / "bundle-manifest.json"
    if manifest_path.exists():
        if json.loads(manifest_path.read_text()) != content:
            raise ValueError("Bundle changed after this session was assigned")
    else:
        save_new(manifest_path, content)
    fleet_path = session / "fleet.json"
    if fleet_path.exists():
        record = json.loads(fleet_path.read_text())
        instance = describe_instance(ec2, identity, record["instance_id"])
        if instance["State"]["Name"] == "stopped":
            raise ValueError("Stage never restarts a stopped instance; use explicit resume")
        if instance["State"]["Name"] in ("terminated", "shutting-down"):
            raise ValueError("Session instance terminated; create a new session")
    else:
        instance = run_instance(ec2, identity)
    if instance["State"]["Name"] == "stopped":
        raise ValueError("Stage never restarts a stopped instance; use explicit resume")
    ec2.get_waiter("instance_running").wait(InstanceIds=[instance["InstanceId"]],
                                            WaiterConfig={"Delay": 10, "MaxAttempts": 45})
    instance = describe_instance(ec2, identity, instance["InstanceId"])
    record = binding_from_instance(identity, instance)
    if fleet_path.exists():
        previous = json.loads(fleet_path.read_text())
        if previous["instance_id"] != record["instance_id"] or previous["volume_ids"] != record["volume_ids"]:
            raise ValueError("Existing fleet binding changed")
        replace_json(fleet_path, record)
    else:
        save_new(fleet_path, record)
    verify_volumes(ec2, record)
    readiness_path = session / "readiness.json"
    if readiness_path.exists():
        readiness = json.loads(readiness_path.read_text())
        if readiness.get("status") != "ready" or readiness.get("instance_id") != record["instance_id"]:
            raise ValueError("Existing readiness receipt is invalid")
        return {"session": str(session), "instance_id": record["instance_id"], "app": app,
                "owner": record["owner"], "readiness": str(readiness_path)}
    archive_existing(session / "stage-failure.json")
    try:
        bootstrap_path = session / "bootstrap.json"
        if bootstrap_path.exists():
            bootstrap_record = json.loads(bootstrap_path.read_text())
            verified = (bootstrap_record.get("direct_ssh_verified") if record.get("bootstrap_mode") == "direct_ssh"
                        else bootstrap_record.get("public_key_installed"))
            if bootstrap_record.get("instance_id") != record["instance_id"] or not verified:
                raise ValueError("Bootstrap receipt does not match this instance")
        else:
            save_new(bootstrap_path, bootstrap(record))

        guest_setup = upload_to_user(record, session, ROOT / "runtime/guest_setup.sh")
        setup_command = shlex.join(["bash", guest_setup, record["instance_id"],
                                    record["volume_ids"]["/dev/sdf"], record.get("ssh_user", "user")])
        remote_exec_logged(record, session, setup_command, "guest-setup", timeout=3600)
        remote_exec(record, session, "rm -f -- " + shlex.quote(guest_setup), user="user")

        package = upload_to_user(record, session, ROOT / "tasks" / app / "software", recursive=True, timeout=2400)
        build = f"/var/lib/swe-gui/build/{app}"
        private_stage = build + "/stage"
        install_command = (
            "set -euo pipefail; "
            f"install -d -o root -g root -m 0700 {shlex.quote(build)} {shlex.quote(private_stage)}; "
            f"cp -a {shlex.quote(package)}/. {shlex.quote(private_stage)}/; "
            f"chown -R root:root {shlex.quote(build)}; "
            f"chmod 0700 {shlex.quote(build)} {shlex.quote(private_stage)}; "
            f"rm -rf -- {shlex.quote(package)}; "
            f"cd {shlex.quote(private_stage)}; "
            f"env TMPDIR=/opt/swe-gui/tmp DEBIAN_FRONTEND=noninteractive PATH=/opt/swe-gui/bin:$PATH bash install.sh; "
            f"cd /; rm -rf -- {shlex.quote(private_stage)}"
        )
        remote_exec_logged(record, session, install_command, "app-install", timeout=14400)
        checks = (
            f"test -d /opt/swe-gui/apps/{app} && test -x /opt/swe-gui/bin/{app}"
            f" && test -f /opt/swe-gui/apps/{app}/install-receipt.json"
            f" && test \"$(stat -c '%U:%G:%a' {shlex.quote(build)})\" = root:root:700"
            f" && test ! -e {shlex.quote(private_stage)}"
        )
        remote_exec(record, session, checks)
        installed_path = session / "install-receipt.json"
        download_file(record, session, f"/opt/swe-gui/apps/{app}/install-receipt.json", installed_path)
        installed = json.loads(installed_path.read_text())
        if installed.get("app") != app or installed.get("build_result") != "success":
            raise ValueError("Application install receipt did not report a matching successful build")

        manual_archive = f"/opt/swe-gui/manuals/{app}.tar.gz"
        manual_dir = f"/opt/swe-gui/manuals/{app}"
        upload_file(record, session, files["manuals.tar.gz"], manual_archive)
        remote_exec(record, session,
                    f"rm -rf -- {shlex.quote(manual_dir)} && "
                    f"install -d -o root -g root -m 0755 {shlex.quote(manual_dir)} && "
                    f"tar --extract --gzip --file {shlex.quote(manual_archive)} "
                    f"--directory {shlex.quote(manual_dir)} --no-same-owner --no-same-permissions && "
                    f"install -o root -g root -m 0644 {shlex.quote(manual_dir + '/provenance.json')} "
                    f"/opt/swe-gui/provenance/{app}.json && "
                    f"rm -f -- {shlex.quote(manual_archive)}", timeout=300)
        for name in ("system.md", "user.txt", "report_template.html"):
            upload_file(record, session, files["task/" + name], "/opt/swe-gui/task/" + name)
        for name in ("test.sh", "validate_report.py"):
            upload_file(record, session, files["task/" + name], "/opt/swe-gui/task/" + name)
        remote_exec(record, session,
                    f"find /opt/swe-gui/manuals/{app} -type d -exec chmod 0755 {{}} +"
                    f" && find /opt/swe-gui/manuals/{app} -type f -exec chmod 0644 {{}} +"
                    " && test -d /home/qa/work && test -d /home/qa/output"
                    " && test ! -e /home/qa/output/qa_report.html")
        readiness = {"status": "ready", "app": app, "owner": record["owner"],
                     "instance_id": record["instance_id"], "image_id": identity["image_id"], "region": identity["region"],
                     "manifest_sha256": sha256(manifest_path),
                     "installed_receipt_sha256": sha256(installed_path), "staged_at": utc(),
                     "guest_paths": {"app": f"/opt/swe-gui/apps/{app}",
                                     "entrypoint": f"/opt/swe-gui/bin/{app}",
                                     "manual": f"/opt/swe-gui/manuals/{app}/README.md",
                                     "system": "/opt/swe-gui/task/system.md",
                                     "user": "/opt/swe-gui/task/user.txt",
                                     "template": "/opt/swe-gui/task/report_template.html",
                                     "work": "/home/qa/work",
                                     "report": "/home/qa/output/qa_report.html"},
                     "model_attempt": False, "scoring_status": "pending", "rewards": None}
        save_new(readiness_path, readiness)
        return {"session": str(session), "instance_id": record["instance_id"], "app": app,
                "owner": record["owner"], "readiness": str(readiness_path)}
    except BaseException as exc:
        replace_json(session / "stage-failure.json", {"instance_id": record["instance_id"],
                                                      "app": app, "time": utc(),
                                                      "error_type": type(exc).__name__, "error": str(exc)})
        raise


def smoke(ec2, session: Path) -> dict:
    record, _ = load_binding(session, ec2, running=True)
    readiness = json.loads((session / "readiness.json").read_text())
    if readiness.get("status") != "ready" or readiness.get("instance_id") != record["instance_id"]:
        raise ValueError("Smoke requires a staged owned instance")
    if (session / "smoke.json").exists():
        previous = json.loads((session / "smoke.json").read_text())
        if previous.get("instance_id") == record["instance_id"]:
            return previous
    archive_existing(session / "smoke-artifacts")
    upload_file(record, session, ROOT / "runtime/guest_smoke.py", "/home/qa/guest_smoke.py")
    command = shlex.join(["python3", "/home/qa/guest_smoke.py", record["app"],
                           record["instance_id"], f"/opt/swe-gui/bin/{record['app']}"])
    failure = None
    try:
        done = remote_exec(record, session, command, user="qa", timeout=200)
        guest_receipt = json.loads(done.stdout.decode(errors="replace").splitlines()[-1])
        if guest_receipt.get("instance_id") != record["instance_id"] or not guest_receipt.get("nonblank"):
            raise ValueError("Guest GUI smoke receipt failed identity or screenshot check")
    except BaseException as exc:
        failure = exc
    finally:
        source = "/home/qa/output/infra_smoke"
        target = session / "smoke-artifacts"
        if not target.exists():
            try:
                download_dir(record, session, source, target)
            except Exception:
                if failure is None:
                    raise
        private = f"/var/lib/swe-gui/build/{record['app']}/smoke"
        move = (f"if test -d {shlex.quote(source)}; then "
                f"install -d -m 0700 {shlex.quote(private)}; "
                f"cp -a {shlex.quote(source)}/. {shlex.quote(private)}/; "
                f"chown -R root:root {shlex.quote(private)}; "
                f"rm -rf -- {shlex.quote(source)}; fi; "
                "rm -f -- /home/qa/guest_smoke.py")
        remote_exec(record, session, move)
    if failure:
        raise failure
    receipt = json.loads((session / "smoke-artifacts/receipt.json").read_text())
    if receipt.get("screenshot_sha256") != sha256(session / "smoke-artifacts/application.png"):
        raise ValueError("GUI smoke screenshot hash changed during collection")
    result = {"session": str(session), "instance_id": record["instance_id"], "app": record["app"],
              "smoke_receipt": str(session / "smoke-artifacts/receipt.json"),
              "screenshot": str(session / "smoke-artifacts/application.png"),
              "model_attempt": False, "smoke_complete": True, "checked_at": utc()}
    save_new(session / "smoke.json", result)
    return result


def install_agent(ec2, session: Path, agent: str) -> dict:
    agent = normalize_backend(agent)
    spec = backend_spec(agent)
    if (session / "network-seal.json").exists():
        raise ValueError("Agent installation must finish before sealing; create a fresh session")
    record, _ = load_binding(session, ec2, running=True)
    readiness = json.loads((session / "readiness.json").read_text())
    if readiness.get("status") != "ready" or readiness.get("instance_id") != record["instance_id"]:
        raise ValueError("Agent installation requires a staged owned instance")
    source = ROOT / "runtime" / "agents" / agent
    target = "/home/qa/.local/share/swe-sweep-gui-agent"
    for name in ("install.sh", "guest_run.py"):
        upload_file(record, session, source / name, target + "/" + name)
    for name in ("supervisor.py", "agent_backends.py", "submission.py"):
        upload_file(record, session, ROOT / "runtime/agents" / name, target + "/" + name)
    remote_exec_logged(record, session, "/bin/bash " + target + "/install.sh", "agent-install", timeout=1800)
    cli = spec["cli_path"]
    check = remote_exec(record, session, shlex.quote(cli) + " --version", user="qa")
    version = check.stdout.decode(errors="replace").strip()
    if version != spec["cli_version"]:
        raise ValueError(f"Installed agent version mismatch: {version}")
    result = {"agent": agent, "instance_id": record["instance_id"],
              "cli_version": version, "installer_sha256": sha256(source / "install.sh"),
              "installed_at": utc(), "credential_installed": False,
              "stdout_log": str(session / "agent-install.stdout.log"),
              "stderr_log": str(session / "agent-install.stderr.log")}
    archive_existing(session / "agent-install.json")
    save_new(session / "agent-install.json", result)
    return result


def seal_network(ec2, session: Path) -> dict:
    if __package__:
        from .environment import network
    else:
        from environment import network
    return network.seal_network(ec2, session)


def verify_network(ec2, session: Path) -> dict:
    if __package__:
        from .environment import network
    else:
        from environment import network
    return network.verify_network(ec2, session)


COLLECTION_RECEIPT_SCRIPT = r'''import json,pathlib,re
runs=pathlib.Path('/home/qa/output/agent_runs')
paths=sorted(p/'run_receipt.json' for p in runs.glob('attempt-*')
             if p.is_dir() and not p.is_symlink()
             and re.fullmatch(r'attempt-[0-9a-f]{32}',p.name)
             and (p/'run_receipt.json').exists())
if len(paths)>1: raise ValueError('multiple guest run receipts')
if not paths:
 print(json.dumps({'attempt':None,'receipt':None}))
else:
 path=paths[0]
 if path.is_symlink() or not path.is_file(): raise ValueError('linked guest run receipt')
 receipt=json.loads(path.read_text())
 keys=('phase','instance_id','completion_reason','submission','report_sha256',
       'coverage_sha256','submitted_elapsed_seconds')
 print(json.dumps({'attempt':path.parent.name,
                   'receipt':{key:receipt.get(key) for key in keys}}))
'''


def collect(ec2, session: Path) -> dict:
    record, instance = load_binding(session, ec2)
    existing = session / "collection.json"
    if instance["State"]["Name"] != "running":
        if existing.is_file():
            return json.loads(existing.read_text())
        raise ValueError("Collect requires a running instance or existing collection receipt")
    observed = remote_exec(record, session, "python3 -c " + shlex.quote(COLLECTION_RECEIPT_SCRIPT),
                           user="qa", timeout=30)
    inventory = json.loads(observed.stdout.decode("utf-8"))
    receipt = inventory.get("receipt") or {}
    submitted = receipt.get("completion_reason") == "submitted"
    attempt = inventory.get("attempt")
    if submitted:
        submission = receipt.get("submission")
        if (not re.fullmatch(r"attempt-[0-9a-f]{32}", attempt or "")
                or not isinstance(submission, dict) or submission.get("attempt") != attempt
                or receipt.get("instance_id") != record["instance_id"]
                or receipt.get("phase") != "exited"):
            raise ValueError("Submitted receipt does not match the owned attempt")
    recovered = sorted((session / "recovered-agent-runs").rglob("run_receipt.json"))
    if recovered:
        if len(recovered) != 1 or recovered[0].parent.name != attempt:
            raise ValueError("Recovered receipt differs from guest attempt")
        local = json.loads(recovered[0].read_text(encoding="utf-8"))
        if (local.get("completion_reason") != receipt.get("completion_reason")
                or local.get("submission") != receipt.get("submission")):
            raise ValueError("Recovered receipt differs from live guest receipt")
    artifacts = {}
    for name in ("qa_report.html", "coverage.html"):
        source = (f"/home/qa/output/agent_runs/{attempt}/submission/{name}"
                  if submitted else "/home/qa/output/" + name)
        probe = remote_exec(record, session,
                            f"if test -f {source} && test ! -L {source}; then echo present; else echo missing; fi")
        present = probe.stdout.decode(errors="replace").strip() == "present"
        target = session / name
        if present:
            temporary = session / (name + ".download")
            download_file(record, session, source, temporary)
            if temporary.stat().st_size == 0:
                temporary.unlink()
                raise ValueError(f"Guest {name} is empty")
            if submitted:
                kind = "report" if name == "qa_report.html" else "coverage"
                digest = sha256(temporary)
                if (digest != receipt.get(f"{kind}_sha256")
                        or digest != submission.get(f"{kind}_sha256")):
                    temporary.unlink()
                    raise ValueError(f"Submitted {kind} snapshot hash differs")
            if target.exists() and sha256(target) != sha256(temporary):
                temporary.unlink()
                raise ValueError(f"Previously collected {name} changed; preserve attempts separately")
            temporary.replace(target)
        artifacts[name] = {"present": present, "path": str(target) if present else None,
                           "sha256": sha256(target) if present else None}
    result = {"session": str(session), "instance_id": record["instance_id"],
              "report_present": artifacts["qa_report.html"]["present"],
              "report_path": artifacts["qa_report.html"]["path"],
              "report_sha256": artifacts["qa_report.html"]["sha256"],
              "coverage_present": artifacts["coverage.html"]["present"],
              "coverage_path": artifacts["coverage.html"]["path"],
              "coverage_sha256": artifacts["coverage.html"]["sha256"],
              "completion_reason": receipt.get("completion_reason"),
              "submission": receipt.get("submission") if submitted else None,
              "submitted_elapsed_seconds": receipt.get("submitted_elapsed_seconds") if submitted else None,
              "source_attempt": attempt if submitted else None,
              "scoring_status": "pending", "rewards": None, "collected_at": utc()}
    replace_json(existing, result)
    return result


EXIT_CONFIRM_SCRIPT = r'''import json,os,pathlib,re,sys
runs=pathlib.Path('/home/qa/output/agent_runs')
requested,expected=sys.argv[1:]
attempts=sorted(p for p in runs.glob('attempt-*') if p.is_dir() and re.fullmatch(r'attempt-[0-9a-f]{32}',p.name)) if runs.is_dir() else []
chosen=[p for p in attempts if p.name==requested] if requested else attempts
result={'agent_exit_confirmed':False,'attempt':chosen[0].name if len(chosen)==1 else None}
if len(chosen)!=1:
 result['reason']='attempt_not_found' if not chosen else 'ambiguous_attempts'
 print(json.dumps(result));sys.exit(0)
path=chosen[0]/'run_receipt.json'
if not path.is_file() or path.is_symlink():
 result['reason']='receipt_missing';print(json.dumps(result));sys.exit(0)
receipt=json.loads(path.read_text())
if receipt.get('instance_id')!=expected:
 result['reason']='receipt_instance_mismatch';print(json.dumps(result));sys.exit(0)
def argv(pid):
 try:
  p=pathlib.Path('/proc')/str(pid)
  if p.stat().st_uid!=1001:return []
  return [a.decode(errors='replace') for a in (p/'cmdline').read_bytes().split(b'\0') if a]
 except (FileNotFoundError,ProcessLookupError,PermissionError):return []
live=[]
for p in pathlib.Path('/proc').iterdir():
 if not p.name.isdigit():continue
 args=argv(int(p.name))
 if any(a.endswith('/guest_run.py') for a in args) and '--attempt' in args:
  i=args.index('--attempt')
  if i+1<len(args) and args[i+1]==chosen[0].name:live.append(int(p.name))
groups={entry.get('child_pid') for entry in receipt.get('turns',[])}
if isinstance(receipt.get('current_turn'),dict):groups.add(receipt['current_turn'].get('child_pid'))
groups={pid for pid in groups if isinstance(pid,int) and pid>1}
for p in pathlib.Path('/proc').iterdir():
 if not p.name.isdigit():continue
 pid=int(p.name);args=argv(pid)
 if not args:continue
 try:executable=os.readlink(p/'exe')
 except (FileNotFoundError,ProcessLookupError,PermissionError,OSError):executable=''
 codex=any('codex-linux-x64' in a or a.endswith('/codex') for a in args[:1])
 claude=executable=='/home/qa/.local/share/swe-sweep-gui-claude-code/claude'
 if not codex and not claude:continue
 try:group=os.getpgid(pid)
 except ProcessLookupError:continue
 if group in groups:live.append(pid)
result.update(receipt_phase=receipt.get('phase'),live_pids=sorted(set(live)),
              reason='process_still_running' if live else 'receipt_not_exited' if receipt.get('phase')!='exited' else None)
result['agent_exit_confirmed']=not live and receipt.get('phase')=='exited'
print(json.dumps(result))
'''


def exit_confirm(ec2, session: Path, attempt: str | None = None) -> dict:
    if attempt is not None and not re.fullmatch(r"attempt-[0-9a-f]{32}", attempt):
        raise ValueError("--attempt must identify one exact guest run")
    record, _ = load_binding(session, ec2, running=True)
    command = shlex.join(["python3", "-c", EXIT_CONFIRM_SCRIPT, attempt or "", record["instance_id"]])
    done = remote_exec(record, session, command, timeout=60)
    result = json.loads(done.stdout.decode())
    result.update(session=str(session), instance_id=record["instance_id"], checked_at=utc())
    replace_json(session / "exit-confirm.json", result)
    return result


def stop_remaining(deadline: float, cap: float | None = None) -> float:
    remaining = deadline - time.monotonic()
    if remaining <= 0:
        raise TimeoutError("Owned-instance stop deadline exceeded")
    return min(remaining, cap) if cap is not None else remaining


def wait_stop_state(ec2, record: dict, states: set[str], deadline: float) -> dict:
    """Poll by elapsed time, including API duration, rather than waiter attempts."""
    while True:
        stop_remaining(deadline)
        instance = describe_instance(ec2, record, record["instance_id"])
        state = instance["State"]["Name"]
        if state in states:
            return instance
        if state not in {"pending", "running", "stopping", "stopped"}:
            raise ValueError(f"Cannot stop instance in state {state}")
        time.sleep(stop_remaining(deadline, 5))


def stop(ec2, session: Path) -> dict:
    deadline = time.monotonic() + STOP_OPERATION_SECONDS
    record, instance = load_binding(session, ec2)
    collection_path = session / "collection.json"
    if not collection_path.is_file() or collection_path.is_symlink():
        raise ValueError("Normal stop requires a verified collection receipt; request host-side review")
    collection = json.loads(collection_path.read_text(encoding="utf-8"))
    if (collection.get("session") != str(session) or
            collection.get("instance_id") != record["instance_id"] or
            not isinstance(collection.get("collected_at"), str)):
        raise ValueError("Collection receipt does not match the owned session and instance")
    for name, prefix in (("qa_report.html", "report"), ("coverage.html", "coverage")):
        if collection.get(prefix + "_present") is not True:
            raise ValueError(f"Normal stop requires collected {name}; request host-side review")
        artifact = session / name
        if (artifact.is_symlink() or not artifact.is_file() or not artifact.stat().st_size or
                collection.get(prefix + "_path") != str(artifact) or
                collection.get(prefix + "_sha256") != sha256(artifact)):
            raise ValueError(f"Collected {name} is missing or changed")
    return stop_owned(ec2, session, record, instance, deadline=deadline)


def stop_smoke(ec2, session: Path) -> dict:
    """Preserve a smoke-only instance after its collected GUI receipt is verified."""
    deadline = time.monotonic() + STOP_OPERATION_SECONDS
    record, instance = load_binding(session, ec2)
    if any((session / name).exists() for name in ("agent-install.json", "network-seal.json")):
        raise ValueError("Smoke-only stop cannot close an agent or report session")
    collection_path = session / "collection.json"
    if collection_path.exists():
        if collection_path.is_symlink() or not collection_path.is_file():
            raise ValueError("Smoke collection receipt is not a regular file")
        collection = json.loads(collection_path.read_text())
        if (collection.get("session") != str(session) or
                collection.get("instance_id") != record["instance_id"] or
                collection.get("report_present") is not False or
                collection.get("coverage_present") is not False):
            raise ValueError("Smoke-only stop cannot close a report collection")
    jobs_path = session / "harbor_jobs"
    if jobs_path.exists():
        if jobs_path.is_symlink() or not jobs_path.is_dir():
            raise ValueError("Smoke Harbor jobs path is invalid")
        jobs = list(jobs_path.iterdir())
        if len(jobs) != 1 or jobs[0].is_symlink() or not jobs[0].is_dir():
            raise ValueError("Smoke-only stop requires one completed Harbor smoke job")
        job = jobs[0]
        config = json.loads((job / "config.json").read_text())
        result = json.loads((job / "result.json").read_text())
        trials = [path for path in job.iterdir() if path.is_dir() and path.name.startswith(record["app"] + "__")]
        if (config.get("job_name") != job.name or
                not job.name.startswith(f"swe-sweep-gui-{record['app']}-smoke-{session.name}") or
                config.get("agents") != [{"import_path": "runtime.harbor_adapter:SWESweepGUISmokeAgent", "override_timeout_sec": 23400}] or
                config.get("environment", {}).get("kwargs", {}).get("stage_session") != str(session) or
                result.get("n_total_trials") != 1 or
                result.get("stats", {}).get("n_completed_trials") != 1 or
                result.get("stats", {}).get("n_errored_trials") != 0 or
                len(trials) != 1 or trials[0].is_symlink()):
            raise ValueError("Smoke-only stop requires one completed Harbor smoke trial")
        trial = json.loads((trials[0] / "result.json").read_text())
        metadata = trial.get("agent_result", {}).get("metadata", {})
        if (trial.get("exception_info") is not None or
                trial.get("agent_info", {}).get("name") != "swe-sweep-gui-gui-smoke" or
                metadata.get("instance_id") != record["instance_id"] or
                metadata.get("model_attempt") is not False or
                metadata.get("smoke_receipt") != str(session / "smoke-artifacts/receipt.json")):
            raise ValueError("Smoke-only stop trial identity or mode differs")
    readiness_path = session / "readiness.json"
    smoke_path = session / "smoke.json"
    receipt_path = session / "smoke-artifacts/receipt.json"
    screenshot = session / "smoke-artifacts/application.png"
    for path in (readiness_path, smoke_path, receipt_path, screenshot):
        if path.is_symlink() or not path.is_file() or path.stat().st_size == 0:
            raise ValueError("Smoke-only stop requires intact collected smoke evidence")
    readiness = json.loads(readiness_path.read_text())
    smoke = json.loads(smoke_path.read_text())
    receipt = json.loads(receipt_path.read_text())
    if (readiness.get("status") != "ready" or
            readiness.get("instance_id") != record["instance_id"] or
            readiness.get("app") != record["app"] or
            smoke.get("session") != str(session) or
            smoke.get("instance_id") != record["instance_id"] or
            smoke.get("app") != record["app"] or
            smoke.get("smoke_complete") is not True or
            smoke.get("model_attempt") is not False or
            smoke.get("smoke_receipt") != str(receipt_path) or
            smoke.get("screenshot") != str(screenshot) or
            receipt.get("instance_id") != record["instance_id"] or
            receipt.get("app") != record["app"] or
            receipt.get("entrypoint") != f"/opt/swe-gui/bin/{record['app']}" or
            receipt.get("nonblank") is not True or
            receipt.get("screenshot_sha256") != sha256(screenshot)):
        raise ValueError("Smoke-only stop evidence does not match the owned session")
    result = stop_owned(ec2, session, record, instance, deadline=deadline)
    result["stop_basis"] = "verified_smoke_only"
    replace_json(session / "stop.json", result)
    return result


def stop_owned(ec2, session: Path, record: dict, instance: dict, *, failed_stage: bool = False,
               deadline: float | None = None) -> dict:
    deadline = deadline if deadline is not None else time.monotonic() + STOP_OPERATION_SECONDS
    receipt_path = session / ("stop-failed-stage.json" if failed_stage else "stop.json")
    credential_removed = False
    for previous_path in (session / "stop.json", session / "stop-failed-stage.json"):
        if previous_path.is_file():
            previous = json.loads(previous_path.read_text())
            if (previous.get("session") == str(session) and
                    previous.get("instance_id") == record["instance_id"]):
                credential_removed |= previous.get("credential_removed") is True
    collection_path = session / "collection.json"
    report_collected = False
    if collection_path.is_file() and not collection_path.is_symlink():
        report_collected = json.loads(collection_path.read_text()).get("report_present") is True
    result = {"session": str(session), "instance_id": record["instance_id"],
              "stop_complete": False, "credential_removed": credential_removed,
              "report_collected": report_collected}
    if failed_stage:
        result["stage_ready"] = (session / "readiness.json").exists()
    method = "already_stopped"
    try:
        state = instance["State"]["Name"]
        if state == "pending":
            instance = wait_stop_state(ec2, record, {"running", "stopping", "stopped"},
                                       min(deadline, time.monotonic() + STOP_PENDING_WAIT_SECONDS))
            state = instance["State"]["Name"]
        if state == "running":
            guest_stopped = False
            # Recovery must still work when SSH was the original cause of failure.
            # It deliberately leaves unremoved guest credentials explicitly recorded.
            if not failed_stage:
                try:
                    stop_remaining(deadline)
                    behavior = ec2.describe_instance_attribute(
                        InstanceId=record["instance_id"], Attribute="instanceInitiatedShutdownBehavior"
                    )["InstanceInitiatedShutdownBehavior"]["Value"]
                    if behavior != "stop":
                        raise ValueError("Guest shutdown behavior is not stop")
                    remote_exec(record, session,
                                "rm -f -- /home/qa/.codex-swe-sweep-gui/auth.json /home/qa/.codex/auth.json /home/qa/.claude-swe-sweep-gui/settings.json",
                                timeout=stop_remaining(deadline, STOP_SSH_TIMEOUT_SECONDS))
                    result["credential_removed"] = True
                    # Persist before shutdown; recovery may need this after interruption.
                    replace_json(receipt_path, {**result, "checked_at": utc()})
                    unit = "swe-sweep-gui-stop-" + uuid4().hex[:12]
                    remote_exec(record, session,
                                "systemd-run --unit=" + unit + " --on-active=15s /sbin/shutdown -h now",
                                timeout=stop_remaining(deadline, STOP_SSH_TIMEOUT_SECONDS))
                    wait_stop_state(ec2, record, {"stopped"},
                                    min(deadline, time.monotonic() + STOP_GUEST_WAIT_SECONDS))
                    guest_stopped = True
                    method = "guest_shutdown"
                except Exception as exc:
                    result["guest_shutdown_error"] = f"{type(exc).__name__}: {exc}"
            if not guest_stopped:
                if not failed_stage:
                    method = "guest_shutdown_unconfirmed"
                    raise RuntimeError("Normal guest shutdown was not confirmed; host-side review required")
                method = "ec2_recovery" if failed_stage else "ec2_fallback"
                try:
                    stop_remaining(deadline)
                    current = describe_instance(ec2, record, record["instance_id"])
                    mappings = {item["DeviceName"]: item["Ebs"]["VolumeId"]
                                for item in current.get("BlockDeviceMappings", [])}
                    if mappings != record["volume_ids"]:
                        raise ValueError("EC2 EBS mappings changed before stop")
                    stop_remaining(deadline)
                    verify_volumes(ec2, record)
                    state = current["State"]["Name"]
                    if state == "running":
                        stop_remaining(deadline)
                        ec2.stop_instances(InstanceIds=[record["instance_id"]])
                    elif state not in {"stopping", "stopped"}:
                        raise ValueError(f"Cannot stop instance in state {state}")
                    if state != "stopped":
                        wait_stop_state(ec2, record, {"stopped"}, deadline)
                except Exception as exc:
                    result["ec2_fallback_error"] = f"{type(exc).__name__}: {exc}"
                    raise
        elif state == "stopping":
            wait_stop_state(ec2, record, {"stopped"}, deadline)
            method = "already_stopping"
        elif state != "stopped":
            raise ValueError(f"Cannot stop instance in state {state}")
        result.update(cloud_status(ec2, session))
        if (result["instance_state"] != "stopped" or len(result["volumes"]) != 2 or
                any(v["state"] != "in-use" for v in result["volumes"])):
            raise ValueError("Stop did not preserve the exact two owned volumes")
        verified = verify_volumes(ec2, record)
        if {item["device"]: item["volume_id"] for item in verified} != record["volume_ids"]:
            raise ValueError("Stopped instance no longer has its original volume attachments")
        result["original_volume_attachments_verified"] = True
        result["stop_complete"] = True
    except Exception as exc:
        result.update(stop_error=f"{type(exc).__name__}: {exc}", stop_method=method, checked_at=utc())
        replace_json(receipt_path, result)
        raise
    result.update(stop_method=method, checked_at=utc())
    replace_json(receipt_path, result)
    return result


def stop_failed_stage(ec2, session: Path) -> dict:
    deadline = time.monotonic() + STOP_OPERATION_SECONDS
    identity_path = session / "identity.json"
    if not identity_path.is_file():
        raise ValueError("Failed-stage recovery requires a saved session identity")
    identity = json.loads(identity_path.read_text())
    if identity.get("session_dir") != str(session):
        raise ValueError("Session identity path differs from requested session")
    if (identity.get("image_id") != os.environ["AWS_IMAGE_ID"] or
            identity.get("region") != os.environ["AWS_REGION"] or
            identity.get("ssh_host", "private") != os.environ.get("AWS_SSH_HOST", "private")):
        raise ValueError("Configured AMI or region differs from failed-stage identity")
    instance = None
    for attempt in range(15):
        stop_remaining(deadline)
        instance = recover_instance(ec2, identity)
        if instance is not None:
            break
        if attempt < 14:
            time.sleep(stop_remaining(deadline, 2))
    if instance is None:
        if (session / "fleet.json").exists():
            raise ValueError("Saved fleet binding exists but no owned instance was found")
        result = {"session": str(session), "app": identity["app"], "owner": identity["owner"],
                  "instance_state": "not_found", "no_owned_instance": True,
                  "stop_complete": True, "checked_at": utc()}
        replace_json(session / "stop-failed-stage.json", result)
        return result
    if instance["State"]["Name"] == "pending":
        instance = wait_stop_state(ec2, {**identity, "instance_id": instance["InstanceId"]},
                                   {"running", "stopping", "stopped"},
                                   min(deadline, time.monotonic() + STOP_PENDING_WAIT_SECONDS))
    record = binding_from_instance(identity, instance)
    if (session / "fleet.json").exists():
        previous = json.loads((session / "fleet.json").read_text())
        if (previous.get("instance_id") != record["instance_id"] or
                previous.get("volume_ids") != record["volume_ids"] or
                any(previous.get(key) != record.get(key) for key in ("owner", "app", "session_id", "image_id", "region"))):
            raise ValueError("Existing fleet binding differs from recovered owned instance")
    verify_volumes(ec2, record)
    replace_json(session / "fleet.json", record)
    return stop_owned(ec2, session, record, instance, failed_stage=True, deadline=deadline)


def resume(ec2, session: Path) -> dict:
    record, instance = load_binding(session, ec2)
    if not (session / "readiness.json").exists():
        raise ValueError("Cannot resume an instance without stage readiness")
    if (session / "cleanup.json").exists():
        raise ValueError("Cleaned session cannot resume")
    if instance["State"]["Name"] != "stopped":
        raise ValueError("Explicit resume requires the exact session instance to be stopped")
    ec2.start_instances(InstanceIds=[record["instance_id"]])
    ec2.get_waiter("instance_running").wait(InstanceIds=[record["instance_id"]],
                                            WaiterConfig={"Delay": 10, "MaxAttempts": 45})
    instance = describe_instance(ec2, json.loads((session / "identity.json").read_text()), record["instance_id"])
    refreshed = binding_from_instance(json.loads((session / "identity.json").read_text()), instance)
    if refreshed["volume_ids"] != record["volume_ids"]:
        raise ValueError("Volume IDs changed on resume")
    replace_json(session / "fleet.json", refreshed)
    for attempt in range(12):
        try:
            remote_exec(refreshed, session,
                        "mountpoint -q /opt/swe-gui && mountpoint -q /home/qa"
                        " && test \"$(stat -c '%d:%i' /home/qa)\" = \"$(stat -c '%d:%i' /opt/swe-gui/qa-home)\""
                        " && runuser -u qa -- env DISPLAY=:0 XAUTHORITY=/run/user/1001/gdm/Xauthority xrandr --current >/dev/null")
            break
        except RuntimeError:
            if attempt == 11:
                raise
            time.sleep(10)
    result = cloud_status(ec2, session)
    result["resumed"] = True
    replace_json(session / "resume.json", result)
    return result


def cleanup(ec2, session: Path, *, allow_missing_report: bool = False) -> dict:
    record = json.loads((session / "fleet.json").read_text())
    current = cloud_status(ec2, session)
    collection_path = session / "collection.json"
    if not allow_missing_report:
        if not collection_path.exists():
            raise ValueError("Cleanup requires a collection receipt; use --allow-missing-report for an engineering-only session")
        collection = json.loads(collection_path.read_text())
        if not collection.get("report_present") or not collection.get("coverage_present"):
            raise ValueError("Cleanup requires both recovered HTML outputs; use --allow-missing-report for an engineering-only session")
    if current["instance_state"] == "running":
        record, _ = load_binding(session, ec2, running=True)
        remote_exec(record, session,
                    "rm -f -- /home/qa/.codex-swe-sweep-gui/auth.json /home/qa/.codex/auth.json /home/qa/.claude-swe-sweep-gui/settings.json",
                    timeout=STOP_SSH_TIMEOUT_SECONDS)
    if current["instance_state"] not in ("terminated", "shutting-down", "not_found"):
        load_binding(session, ec2)
        ec2.terminate_instances(InstanceIds=[record["instance_id"]])
        ec2.get_waiter("instance_terminated").wait(InstanceIds=[record["instance_id"]],
                                                    WaiterConfig={"Delay": 10, "MaxAttempts": 45})
    result = {}
    for attempt in range(30):
        result = cloud_status(ec2, session)
        if (result["instance_state"] in ("terminated", "not_found") and
                len(result["volumes"]) == 2 and
                all(volume["state"] == "not_found" for volume in result["volumes"])):
            break
        if attempt < 29:
            time.sleep(10)
    result["cleanup_complete"] = (result["instance_state"] in ("terminated", "not_found") and
                                  len(result["volumes"]) == 2 and
                                  all(volume["state"] == "not_found" for volume in result["volumes"]))
    result["report_present"] = (json.loads(collection_path.read_text()).get("report_present")
                                if collection_path.exists() else False)
    replace_json(session / "cleanup.json", result)
    if not result["cleanup_complete"]:
        raise RuntimeError("Owned instance or volumes remain; inspect cleanup.json")
    return result


def run_cli() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=("preflight", "dry-run", "stage", "status", "smoke", "install-agent", "collect",
                                            "exit-confirm", "stop", "stop-smoke", "stop-failed-stage", "resume", "cleanup", "exec", "upload-file",
                                            "upload-dir", "download-file", "download-dir", "upload-secret"))
    parser.add_argument("--session", type=Path)
    parser.add_argument("--app", choices=APPS)
    parser.add_argument("--agent", choices=BACKENDS, default="codex")
    parser.add_argument("--owner")
    parser.add_argument("--attempt")
    parser.add_argument("--env-file", type=Path)
    parser.add_argument("--provider-python", help=argparse.SUPPRESS)
    parser.add_argument("--source")
    parser.add_argument("--target")
    parser.add_argument("--command-text", "--command", dest="guest_command")
    parser.add_argument("--user", default="qa")
    parser.add_argument("--cwd")
    parser.add_argument("--env", action="append", default=[])
    parser.add_argument("--timeout", type=int, default=1200)
    parser.add_argument("--allow-missing-report", action="store_true")
    args = parser.parse_args()
    if args.command == "preflight":
        if not args.app:
            parser.error("preflight requires --app")
        info = load_env(args.env_file)
        local = local_preflight()
        cloud = cloud_preflight(ec2_client(), info)
        result = {"app": args.app, "image_id": info["image_id"], "region": info["region"],
                  "instance_type": "t3.2xlarge", "provider_python": sys.executable,
                  "bundle_file_count": len(manifest(args.app)), **info, **local, **cloud}
        print(json.dumps(result, indent=2))
        return
    if not args.session:
        parser.error("--session is required")
    session = session_path(args.session)
    load_env(args.env_file)
    ec2 = ec2_client()
    if args.command == "dry-run":
        if not args.app:
            parser.error("dry-run requires --app")
        identity_path = session / "identity.json"
        if not identity_path.is_file():
            raise ValueError("dry-run requires an existing session identity")
        identity = json.loads(identity_path.read_text())
        if identity["app"] != args.app or identity["session_dir"] != str(session):
            raise ValueError("dry-run session identity does not match app or path")
        result = dry_run_instance(ec2, identity)
    elif args.command == "stage":
        if not args.app:
            parser.error("stage requires --app")
        result = stage(ec2, session, args.app, args.owner)
    elif args.command == "status":
        result = cloud_status(ec2, session)
    elif args.command == "smoke":
        result = smoke(ec2, session)
    elif args.command == "install-agent":
        result = install_agent(ec2, session, args.agent)
    elif args.command == "collect":
        result = collect(ec2, session)
    elif args.command == "exit-confirm":
        result = exit_confirm(ec2, session, args.attempt)
    elif args.command == "stop":
        result = stop(ec2, session)
    elif args.command == "stop-smoke":
        result = stop_smoke(ec2, session)
    elif args.command == "stop-failed-stage":
        result = stop_failed_stage(ec2, session)
    elif args.command == "resume":
        result = resume(ec2, session)
    elif args.command == "cleanup":
        result = cleanup(ec2, session, allow_missing_report=args.allow_missing_report)
    else:
        record, _ = load_binding(session, ec2, running=True)
        if args.command == "exec":
            if args.guest_command is None:
                parser.error("exec requires --command")
            user = {"1001": "qa", "0": "root", "1000": "user"}.get(args.user, args.user)
            command = args.guest_command
            if args.cwd:
                cwd = guest_path(args.cwd)
                command = "cd " + shlex.quote(cwd) + " && " + command
            if args.env:
                values = []
                for item in args.env:
                    name, separator, value = item.partition("=")
                    if not separator or not re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", name):
                        raise ValueError("--env requires KEY=VALUE")
                    values.append(name + "=" + value)
                command = "env " + " ".join(shlex.quote(item) for item in values) + " bash -lc " + shlex.quote(command)
            done = remote_exec(record, session, command, user=user, timeout=args.timeout, check=False)
            result = {"stdout": done.stdout.decode(errors="replace"),
                      "stderr": done.stderr.decode(errors="replace"), "return_code": done.returncode}
        elif args.command in ("upload-file", "upload-dir", "upload-secret"):
            if not args.source or not args.target:
                parser.error("upload requires --source and --target")
            source = Path(args.source).expanduser().absolute()
            if args.command == "upload-dir":
                upload_dir(record, session, source, args.target)
            else:
                upload_file(record, session, source, args.target, secret=args.command == "upload-secret")
            result = {"ok": True, "target": args.target}
            if args.command != "upload-secret":
                result["source"] = str(source)
        elif args.command in ("download-file", "download-dir"):
            if not args.source or not args.target:
                parser.error("download requires --source and --target")
            target = Path(args.target).expanduser().absolute()
            if args.command == "download-file":
                download_file(record, session, args.source, target)
            else:
                download_dir(record, session, args.source, target)
            result = {"ok": True, "source": args.source, "target": str(target)}
        else:
            raise AssertionError(args.command)
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    run_cli()
