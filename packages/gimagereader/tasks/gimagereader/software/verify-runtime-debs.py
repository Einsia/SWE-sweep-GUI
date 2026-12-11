#!/usr/bin/env python3
"""Verify bundled Qt packages against the original signed Ubuntu package index."""
import hashlib
import json
import lzma
from pathlib import Path
import subprocess
import sys


def verify(software_dir):
    proof = software_dir / "provenance/pinned-qt"
    metadata = json.loads((proof / "manifest.json").read_text())
    release_path = proof / "InRelease"
    verified = subprocess.run(
        ["gpgv", "--status-fd", "1", "--keyring",
         "/usr/share/keyrings/ubuntu-archive-keyring.gpg", str(release_path)],
        capture_output=True, text=True, check=True,
    )
    fingerprint = "F6ECB3762474EDA9D21B7022871920D1991BC93C"
    if "VALIDSIG " + fingerprint + " " not in verified.stdout:
        raise ValueError("Ubuntu archive signing key did not match")
    release = release_path.read_bytes()
    if hashlib.sha256(release).hexdigest() != metadata["inrelease_sha256"]:
        raise ValueError("Ubuntu InRelease digest did not match")
    package_bytes = lzma.decompress((proof / "Packages.xz").read_bytes())
    expected_index = [hashlib.sha256(package_bytes).hexdigest(),
                      str(len(package_bytes)), "universe/binary-amd64/Packages"]
    sha_section = release.decode().split("\nSHA256:\n", 1)[1].split("\n\n", 1)[0]
    if not any(line.split() == expected_index for line in sha_section.splitlines()):
        raise ValueError("Packages index does not match signed SHA256")
    critical = json.loads((software_dir / "provenance/runtime.json").read_text())["critical_runtime_dependencies"]
    required = {name: version for name, version in critical.items()
                if version == "5.15.3+dfsg-2ubuntu0.2"}
    if len(required) != 8 or set(required) != set(metadata["packages"]):
        raise ValueError("Bundled package set does not match frozen dependencies")
    dependency_pins = set((software_dir / "runtime-dependencies.txt").read_text().splitlines())
    signed_records = {}
    for stanza in package_bytes.decode().split("\n\n"):
        fields = dict(line.split(": ", 1) for line in stanza.splitlines()
                      if ": " in line and not line.startswith(" "))
        name = fields.get("Package")
        if (name in required and fields.get("Version") == required[name]
                and fields.get("Architecture") == "amd64"):
            if name in signed_records:
                raise ValueError("Duplicate package in signed index: " + name)
            signed_records[name] = fields
    if set(signed_records) != set(required):
        raise ValueError("Signed index is missing a required package")
    result = []
    for name in sorted(required):
        fields = signed_records[name]
        if name + "=" + required[name] not in dependency_pins:
            raise ValueError("Runtime pin does not match frozen dependency: " + name)
        record = metadata["packages"][name]
        for key in ["Package", "Version", "Architecture", "Filename", "Size", "SHA256"]:
            if record[key] != fields[key]:
                raise ValueError("Provenance does not match signed index: " + name)
        payload = software_dir / "assets/pinned-qt" / Path(fields["Filename"]).name
        payload_bytes = payload.read_bytes()
        if (len(payload_bytes) != int(fields["Size"])
                or hashlib.sha256(payload_bytes).hexdigest() != fields["SHA256"]):
            raise ValueError("Bundled package digest did not match: " + name)
        result.append(str(payload.resolve()))
    return result


if __name__ == "__main__":
    try:
        print("\n".join(verify(Path(__file__).resolve().parent)))
    except (ValueError, KeyError, OSError, subprocess.CalledProcessError) as error:
        raise SystemExit("Pinned Qt package verification failed: " + str(error))
