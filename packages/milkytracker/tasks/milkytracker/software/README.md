# milkytracker runtime

`install.sh` installs milkytracker 1.05.01 from source commit `ec05806e83c760bc92a3c779d81b0245cc5f4e7c` for Ubuntu 22.04. It verifies the bundled runtime and installs required dependencies. `launcher.sh` starts the application.


`manuals.tar.gz` contains offline guidance.

## Additional ordinary input fixtures

The installer copies `fixtures/` to `/opt/swe-gui/fixtures/milkytracker/`. These are ordinary inputs without expected answers. Copy an input to a writable working directory before changing it.

- `channel32-target.it`
- `channel33-target.it`
- `milky.xm`
