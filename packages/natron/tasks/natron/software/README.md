# Natron fixed runtime asset

The package installs `assets/raw.ocio` to the application share directory and sets `OCIO` in the launcher. It supplies a deterministic passthrough color environment; it is not a substitute for testing the actual installed guest.

The runtime archive contains the Ubuntu 22.04 x86_64 build of Natron source
commit `f605382aa1daa41af761fadbbdb68f9b65ad9554`. The installer verifies the
archive and executable hashes and records the version printed on the guest.

The bundled OFX directory contains only Roto and Merge bundles. Transform,
RotoPaint, Read, Write, Text, SeNoise and other plugin workflows require their
corresponding plugins; their availability is not established by this asset.

The embedded version text names a different commit.
