# Catfish fixed runtime

The runtime archive is the selected public artifact of the confirmed
`aeddd23ba23923a99525039275c905fd2c246611` build. `install.sh` checks the
archive digest, installs ordinary Ubuntu 22.04 dependencies and writes the
installed executable identity and observed version to
`/opt/swe-gui/apps/catfish/install-receipt.json`.

The interpreted Catfish modules in the installed runtime are needed to run Catfish.

Evaluation inspection drivers are under `../reference/materials/`.
