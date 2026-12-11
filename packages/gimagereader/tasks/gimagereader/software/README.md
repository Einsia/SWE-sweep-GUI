# gImageReader runtime

Application version: `3.4.3`.

`install.sh` installs the bundled runtime from commit `43baf89546cb0f7574836e6dce6e9f6403472567` at `/opt/swe-gui/app` and links `/opt/swe-gui/apps/gimagereader` to it. The executable requires that prefix. `provenance/runtime.json` records the binary hash and Ubuntu dependency pins.

Eight pinned Qt packages are included under `assets/pinned-qt`. The installer checks the Ubuntu InRelease signature, signed package index, and package hashes using `provenance/pinned-qt/manifest.json`. Other runtime dependencies require APT access.
