# Thorium Reader runtime

`install.sh` installs the Thorium Reader `3.4.1-alpha.1` runtime from source commit `346f83fb8a3ff62f7f3bb26feeec496ac62fec8e`. It verifies the executable hash recorded in `app.json`. The offline guide is a partial quick reference.

## Additional ordinary input fixtures

The installer copies `fixtures/` to `/opt/swe-gui/fixtures/thorium/`. These are ordinary inputs without expected answers. Copy an input to a writable working directory before changing it.

- `garden.epub`
- `arabic-search.epub`
- `pagebreak-no-span-control.epub`
