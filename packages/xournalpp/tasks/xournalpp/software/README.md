# Xournal++ runtime

`install.sh` verifies and installs the runtime archive for source commit `199ccc6e47d6d4aa162db617d4d7c4210ab8ee57`. The files live in `/opt/swe-gui/apps/xournalpp`; a compatibility symlink preserves the compiled `/opt/swe-gui/app` prefix. The launcher is `/opt/swe-gui/bin/xournalpp`.

The installer uses the Ubuntu Jammy `apt-build` helper to install runtime dependencies. It installs `libportaudiocpp0` and `libportaudio2` for the binary, plus `texlive-latex-extra` for TeX editing with `standalone.cls`. Four offline manuals are included.
