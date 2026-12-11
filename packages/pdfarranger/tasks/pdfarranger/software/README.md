# pdfarranger runtime

Application version: `1.14.0`.

`install.sh` installs the bundled runtime for commit `594f7d91a7e63483b312f831514ec8c89bf36522` into `/opt/swe-gui/app` and links `/opt/swe-gui/apps/pdfarranger` to it. The installer verifies the runtime archive, Python ABI, installed files, and bundled dependencies. Ubuntu 22.04 packages come from APT; `img2pdf==0.6.3` comes from pip. `provenance/runtime.json` records the pinned runtime identity.
