# SimpleScreenRecorder runtime

`install.sh` installs SimpleScreenRecorder from source commit `8bab65713a8cd668a76047fa32059d8df8c7d648` for Ubuntu 22.04. It verifies the bundled runtime and installs required dependencies. `launcher.sh` starts the application.

GLInject auto-launch preloads `libssr-glinject.so`; the installer registers the bundled library directory with the guest dynamic loader.

`manuals.tar.gz` contains offline guidance.

## Additional ordinary input fixtures

The installer copies `fixtures/` to `/opt/swe-gui/fixtures/simplescreenrecorder/`. These are ordinary inputs without expected answers. Copy an input to a writable working directory before changing it.

- `glx_fixture`
- `glx_fixture.c`

Evaluation capture configurations are under `../reference/materials/`.
