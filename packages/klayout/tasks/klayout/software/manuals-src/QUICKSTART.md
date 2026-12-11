# KLayout desktop quick start

This task-authored guide covers basic offline use of the installed KLayout
0.30.12 desktop. It is not an upstream manual or a behavior specification.

Start KLayout from a terminal in the desktop session with
`/opt/swe-gui/bin/klayout`. Keep input layouts and your own output files
under `/home/qa/work`. The application can open ordinary GDSII and OASIS
layout files through its File menu. A loaded layout appears in the main view;
the Cells and Layers panes show its hierarchy and layer entries. Use the
visible menus and dialogs to inspect or edit a layout, and use File > Save or
File > Save As when you need a saved copy. Confirm the destination and output
format in the dialog before saving.

For a reproducible comparison, work from a copy of an input file and record
the original file, any changed settings, and the output path. KLayout's Help
menu and on-screen control labels may provide more detailed guidance. This
archive does not include a complete upstream GUI or API reference.
