# Scribus runtime

`install.sh` installs Scribus 1.7.4.svn from source commit `29a55b66a3a262a28713b9c734ae71a4bb20d533` for Ubuntu 22.04. It verifies the bundled runtime and installs required dependencies. `launcher.sh` starts the application.

The installer checks the bundled application and executable, installs Ubuntu 22.04 dependencies from Jammy repositories, and provides the offline English manual chapters. It excludes build headers, CMake metadata, static libraries and Qt test files from the installed application. HarfBuzz ICU and Qt xcb platform libraries are explicit dependencies.

## Additional ordinary input fixtures

The installer copies `fixtures/` to `/opt/swe-gui/fixtures/scribus/`. These are ordinary inputs without expected answers. Copy an input to a writable working directory before changing it.

- `grouped-layout.sla`
- `grouped-text.sla`
- `grouped-action.sla`
- `table-layout.sla`
