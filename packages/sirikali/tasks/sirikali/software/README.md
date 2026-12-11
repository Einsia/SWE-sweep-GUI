# SiriKali fixed runtime

Application version: `1.8.6`.

This package installs the selected published runtime for commit
`ef486c909da22b80048c0975b06b73611ebe5496`. The archive and executable
hashes match the published fixed-build provenance.
The archive contains SiriKali application files only. Runtime dependencies are
installed on the Ubuntu 22.04 guest by `install.sh`.
The installed files live under `/opt/swe-gui/apps/sirikali`. Because the
published binary was built with `/opt/swe-gui/app` as its resource prefix,
the installer creates an exact, checked guest-side compatibility link to the
single-software directory for translations and `sirikali.pkexec`.
