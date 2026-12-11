# ReText runtime

Application version: `8.1.0`.

`install.sh` installs the bundled runtime for commit `171426dcbcbdbaca7b9ef406b77ebcd2fbd9e2e1` into `/opt/swe-gui/app` and links `/opt/swe-gui/apps/retext` to it. The installer verifies the runtime archive, Python ABI, installed files, and bundled dependencies. Ubuntu 22.04 system packages come from APT. `provenance/runtime.json` records the pinned runtime identity.
