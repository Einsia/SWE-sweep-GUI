# Shotcut fixed runtime

This package installs the selected Shotcut build at commit `f364d007c20eef30fbac975e808f89a636f09a93` (version 26.11.17). The frozen runtime contains Qt 6.7.2 and MLT 7.36.0. The installed Shotcut binary must hash to `65f4f7593745e69bce730eca5b00be52edf21e69e40c7c6bfa3f3613f311f8b9`. No source tree or author answer is shipped to the guest.

## Additional ordinary input fixtures

The installer copies `fixtures/` to `/opt/swe-gui/fixtures/shotcut/`. These are ordinary input assets; they contain no expected answers or execution evidence. Copy an input to a disposable writable working directory before changing it.

- `shotcut/sample.mp3`
