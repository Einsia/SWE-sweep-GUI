# RawTherapee fixed runtime

Source commit: `5f486d3678b34c74ba0c63571c17babe20935019`.

The archive contains the RawTherapee GUI, CLI, and installed data. The installer checks the archive SHA-256, installs Ubuntu 22.04 runtime libraries, and writes an installation receipt with the binary hash and commit.

The offline manual archive contains a workflow note and three RawPedia pages. RawPedia revision `e6f1e343b9d3057e5c02e6f91a7abda458a61760` predates the software pin and does not include linked pages or images.

## Additional ordinary input fixtures

The installer copies `fixtures/` to `/opt/swe-gui/fixtures/rawtherapee/`. These are ordinary input assets; they contain no expected answers or execution evidence. Copy an input to a disposable writable working directory before changing it.

- `rawtherapee-x3f/RAW_SIGMA_DP1.X3F`
- `rawtherapee-x3f/AST05226.ARW`
- `rawtherapee-normalize/color-chart-srgb.png`
- `rawtherapee-normalize/tone-on/chart.png.pp3`
- `rawtherapee-normalize/tone-off/chart.png.pp3`
- `rawtherapee-normalize/retinex-on/chart.png.pp3`
- `rawtherapee-normalize/retinex-off/chart.png.pp3`
