# Fritzing runtime

`install.sh` installs Fritzing from source commit `30fb247092eff5f8eff17ccf4d7dd354652cccdb` for Ubuntu 22.04. It verifies the bundled runtime and installs required dependencies. `launcher.sh` starts the application.

The bundle includes Qt 6.8.3 and the Fritzing parts database. The native FZZ version is `1.0.7.2026-07-19.`. The offline workflow guide is partial.

## Additional ordinary input fixtures

The installer copies `fixtures/` to `/opt/swe-gui/fixtures/fritzing/`. These are ordinary inputs without expected answers. Copy an input to a writable working directory before changing it.

- `Bare Expansion Board.fzz`
