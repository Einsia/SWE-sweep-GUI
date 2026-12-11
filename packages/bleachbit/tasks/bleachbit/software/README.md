# BleachBit runtime

`install.sh` installs BleachBit 6.0.2 from source commit `895433b0370c849f52bdda3f545bd583cfe904d9` for Ubuntu 22.04. It verifies the bundled runtime and installs required dependencies. `launcher.sh` starts the application.

The separate `bleachbit-no-psutil` CLI uses Python `-S` with the installed application, so optional site packages are unavailable through that entrypoint. The installer also supplies a root-owned process fixture for ordinary process inspection.

`manuals.tar.gz` contains offline guidance.

## Additional ordinary input fixtures

The installer copies `fixtures/` to `/opt/swe-gui/fixtures/bleachbit/`. These are ordinary inputs without expected answers. Copy an input to a writable working directory before changing it.

- `profiles/control.ini`
- `profiles/target.ini`
- `profiles/plain-file`
