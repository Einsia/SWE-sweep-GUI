# Antares SQL runtime

`install.sh` installs Antares SQL 0.7.34 from source commit `fcd7e404ba2611c2b4336d49e1635c5f0a826e8c` for Ubuntu 22.04. It verifies the bundled runtime and installs required dependencies. `launcher.sh` starts the application.

The installer prepares local MySQL and PostgreSQL databases and writes guest credentials to `/home/qa/work/backend-connections.json` for the bundled workflows.

`manuals.tar.gz` contains offline guidance.
