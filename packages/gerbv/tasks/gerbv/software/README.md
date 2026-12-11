# gerbv runtime

`install.sh` installs gerbv from source commit `16af535a6b3c8112d415cfaa2ac926de907581d5` for Ubuntu 22.04. It verifies the bundled runtime and installs required dependencies. `launcher.sh` starts the application.


`manuals.tar.gz` contains offline guidance.

## Additional ordinary input fixtures

The installer copies `fixtures/` to `/opt/swe-gui/fixtures/gerbv/`. These are ordinary inputs without expected answers. Copy an input to a writable working directory before changing it.

- `cutout-current.gbr`
- `undefined-aperture.gbr`
- `ordinary-circle-control.gbr`
- `aperture-shapes.gbr`
