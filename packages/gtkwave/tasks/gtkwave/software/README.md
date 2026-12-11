# GTKWave fixed build

Application version: `GTKWave Analyzer v4.0.0-prealpha (06a0d44)`.

This package installs GTKWave from the successful Ubuntu 22.04.3 Meson build at commit
`06a0d4418d1706453b36396ca9340597e90cde18`. The included runtime archive
is the public derivative of that build; the application binary SHA-256 is
`5da9abe88d6cf1ec7fefefedb814765c0c844a5e94b4a4f4d14aeeca0597f9ad`.

`sample.vcd` is an ordinary waveform input. The local manual archive retains
the fixed source checkout's documentation tree.

## Additional ordinary input fixtures

The installer copies `fixtures/` to `/opt/swe-gui/fixtures/gtkwave/`. These are ordinary input assets; they contain no expected answers or execution evidence. Copy an input to a disposable writable working directory before changing it.

- `base.vcd`
- `integers.vcd`
- `bounds.fst`
- `simple.stems`
