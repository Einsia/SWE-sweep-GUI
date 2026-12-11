# Sigil fixed runtime

Source commit: `6a21ddbe124dd10d5a9d72d24e818259206e6f65`. Application version: `2.8.0`.

The final package installer and launcher were exercised in an isolated Ubuntu 22.04 x86_64 container on 2026-11-20.

The installer verifies the exact runtime archive and executable hashes, then
installs under `/opt/swe-gui/apps/sigil`. The old build used an absolute
`/opt/swe-gui/app` RPATH, so the installer reserves that path as a symlink
to the package's app directory. One software package is installed per VM.

The bundled guide is an independently versioned, partial 20250912 user guide. The local index lists only included chapters; some original chapter links may lead to omitted material. Consult the guide's `provenance.json` and `README.md` before using it as an expected-behavior source.

Installation places an identical copy at `/home/qa/work/garden.epub` for the QA account.
