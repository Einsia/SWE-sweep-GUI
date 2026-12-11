# MeshLab runtime

`install.sh` installs MeshLab 2025.07 from source commit `af818f4ac74401eea19f1af7b8ad3ef315311033` for Ubuntu 22.04. It verifies the bundled runtime and installs required dependencies. `launcher.sh` starts the application.

The archive is installed at `/opt/swe-gui/apps/meshlab` with a launcher at `/opt/swe-gui/bin/meshlab`.

`manuals.tar.gz` contains offline guidance.

## Additional ordinary input fixtures

The installer copies `fixtures/` to `/opt/swe-gui/fixtures/meshlab/`. These are ordinary inputs without expected answers. Copy an input to a writable working directory before changing it.

- `polygon-off/soccerball_welded.off`
- `polygon-off/soccerball_welded-triangles.off`
- `texture-inputs/missing-texture.obj`
- `texture-inputs/missing-texture.mtl`
- `texture-inputs/control-texture.obj`
- `texture-inputs/control-texture.mtl`
- `texture-inputs/blue.png`
- `geometry/face-sampling-tetra.off`
