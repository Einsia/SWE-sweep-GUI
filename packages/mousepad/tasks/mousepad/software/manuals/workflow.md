# Mousepad offline workflow

Application source revision: `a42ae98d10a0d26bdaff6481ac143e32784445b7`.
This task-authored note describes ordinary use of the included build. It is not
an upstream user manual; the application's visible menu labels are the primary
guide for controls and options.

## Open and edit text

Launch Mousepad from the desktop or run `/opt/swe-gui/bin/mousepad` in the
desktop session. Use File > Open to choose a local plain-text file, or pass a
local filename to the launcher. Edit text in the document pane. Depending on
the opening-mode preference, documents appear in tabs or separate windows;
the window title identifies the active document.

Use File > New for an empty document. To keep an original file intact, choose
File > Save As and select a different local path. File > Save or Ctrl+S writes
the current document. When checking a saved result, reopen that path or inspect
its bytes with an ordinary file tool; the visible editor text alone does not
show every byte-level property of a file.

## Find and display

The Search menu provides Find and Replace. The Find interface has options that
can affect matching, so record their visible state when comparing two searches.
The View menu controls line numbers, current-line highlighting and the color
scheme. Display preferences change how text is shown; they do not by themselves
establish what bytes were saved to disk.

This note covers common local text editing only. It does not specify behavior
for external file changes, network mounts, printing, session recovery or file
metadata; use the application's UI and direct observations for those workflows.
