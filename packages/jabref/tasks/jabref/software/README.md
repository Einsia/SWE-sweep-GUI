# JabRef and JabKit software assets

Both components use source commit `177f0db5cba9bb280b156124b8723c769e09f690`, version `100.0.0`. The GUI bundle includes Corretto JDK 25.0.1; JabKit reuses this JDK.

`install.sh` verifies the GUI archive/JAR and `assets/jabkit-177f0db5.tar.gz`, installs the CLI distribution at `/opt/swe-gui/apps/jabref/runtime/jabkit`, checks the JabKit and JabLib JAR hashes and the 126-file dependency directory, and writes a combined install receipt. CLI dependencies are bundled. The complete installer also installs GUI OS dependencies through apt.

Launch the desktop with `/opt/swe-gui/bin/jabref`. Run `/opt/swe-gui/bin/jabkit --help` for offline CLI commands and append `--help` to a subcommand for options. The CLI launcher uses `/opt/swe-gui/apps/jabref/runtime/jdk`, preserves the caller working directory and forwards arguments. The manual archive remains the existing incomplete quick reference.
