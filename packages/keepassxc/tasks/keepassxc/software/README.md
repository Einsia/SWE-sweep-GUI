# KeePassXC fixed build

The selected public runtime archive was produced from commit `f218280c07eb25d5a3b7d3419b846d0ed4de472d`. The installer verifies the archive and receipt summary, installs the real GUI and CLI, and records the actual installed binary hash and version.

The demo database is a disposable ordinary input from the same selected-source recipe. Its password is in `assets/keepassxc-demo-readme.md`. The launcher opens a private copy when called without arguments; supplied filenames open through the real GUI.
