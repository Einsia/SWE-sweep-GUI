# Czkawka fixed runtime

Application version: `GTK GUI 11.0.0`.

The bundled GTK executable is the 48,392,808-byte binary from the selected
`public-runtime-bundle.tar.gz`, built at commit
`baead759c7d0e31832062418b56de9ae9770000d` with Rust 1.92.0 and the
original build recipe. The installer verifies its SHA-256 before installing it.
It targets an Ubuntu 22.04 x86_64 desktop with GTK 4.6.9. The bundled binary is not an online latest build.

## Additional ordinary input fixtures

The installer copies `fixtures/` to `/opt/swe-gui/fixtures/czkawka/`. These are ordinary input assets; they contain no expected answers or execution evidence. Copy an input to a disposable writable working directory before changing it.

- `images/a.bmp`
- `images/b.bmp`
