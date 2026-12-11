# Bug QA Report

## Basic Information

**Software Under Test:** Xfce Task Manager

**Software Version:** Pinned build cd447f3d14056fef94d780d927f3ca179d1c5c95; installed build; semantic version not exposed by --version; pinned meson.build declares 1.6.0-dev

**Shared Test Environment:** Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, Xorg 1920x1080, ubuntu:GNOME session, GTK 3.24.33, GLib 2.72.4, LANG=en_US.UTF-8. System zone Asia/Hong_Kong (+08:00). Test commands used TZ=UTC.

## Bug List

- Unicode fixture notation: The `\u` escapes below denote literal Unicode characters. Create the exact process name with `ln -s /bin/sleep /home/qa/work/"$(python3 -c 'print("\u6d4b\u8bd5\u8fdb\u7a0b", end="")')"`; run that symlink with argument `180`.

### BUG-001: Right-clicking the CPU column header offers process termination commands

**Environment and Preconditions:**

Pinned Task Manager was open at 1100x837 with a CPU header and a previously selected process row.

**Steps to Reproduce:**

1. Right-click the CPU column header at screen position (1185, 360).
2. Compare the resulting menu with a right-click on a process row at (330, 410).

**Expected Behavior:**

A column-header interaction should offer column controls or no process actions because no process row was targeted.

**Basis for Expected Behavior:**

The header identifies a column, while Stop, Terminate and Kill operate on a selected process; the row context menu provides the corresponding normal control.

**Actual Behavior:**

The CPU-header menu contained Stop, Terminate, Kill, Priority and Copy command line, matching the process-row menu. The previously selected (sd-pam) row remained highlighted.

**Affected Workflow and User Impact:**

A header interaction presents destructive actions for the previously selected process, creating a misleading action context. No termination was performed from the header menu.

**Reproducibility:**
  Consistently reproducible

### BUG-002: A burst of 3000 short-lived processes stalls the Task Manager filter after process exit

**Environment and Preconditions:**

On the pinned Ubuntu/Xorg desktop, Task Manager is running with its top filter focused. Create 100 and 3000 named FIFOs and use a bounded shell chain of cat processes to pass one byte through each size, then allow those processes to exit.

**Steps to Reproduce:**

1. Run the 100-process FIFO chain while repeatedly replacing the top filter text with qa049probe1 through qa049probe12; time each reflected filter value.
2. Run the 3000-process chain and keep entering successive qa049probe values while observing the filter and Task Manager process CPU.
3. Repeat each chain size once under the same live GUI; compare the last filter echo after the large chains with the 100-process control.

**Expected Behavior:**

The GUI filter should continue responding after the transient process chain exits; a burst of short-lived processes should not leave Task Manager busy and unable to reflect filter input for several seconds.

**Basis for Expected Behavior:**

The upstream issue #48 describes a stall starting at 3000 processes, including after their exit. The same session's 100-process control echoes filter edits within 242-295 ms, establishing normal operation for this input and oracle.

**Actual Behavior:**

With 3000 processes, the last filter echo was delayed by 1,630–4,880 ms after the chain exited, and Task Manager used 214–544 CPU ticks across the batch. The post-chain display could still show Processes: 3003. The 100-process control echoed all 12 edits within 242–295 ms and used 32 CPU ticks.

**Affected Workflow and User Impact:**

When many short-lived processes are created, the monitor's filter can stall for seconds and its displayed process count can lag, delaying a user's attempt to inspect or find a process during the burst.

**Reproducibility:**
  Consistently reproducible

### BUG-003: Task Manager drops alternating CJK characters from a process name

**Environment and Preconditions:**

Pinned Task Manager on Ubuntu 22.04.3/Xorg at 1920x1080 with LANG=en_US.UTF-8, the process filter empty and full command lines shown. A live /bin/sleep symlink named \u6d4b\u8bd5\u8fdb\u7a0b has PID 41775; an ASCII symlink named asciiproc has PID 41776.

**Steps to Reproduce:**

1. Create symlinks named \u6d4b\u8bd5\u8fdb\u7a0b and asciiproc to /bin/sleep, then launch each with argument 180.
2. Record the two launched process IDs and confirm their `/proc/<PID>/comm` and `cmdline` entries contain the complete names.
3. Open the pinned Task Manager with the filter empty and compare the two live Task labels.

**Expected Behavior:**

The Task label for PID 41775 should show all four CJK characters in /home/qa/work/\u6d4b\u8bd5\u8fdb\u7a0b 180.

**Basis for Expected Behavior:**

The process name and command line for the exact PID are present in /proc, and upstream issue #88 specifies that CJK names should not lose a character per pair. The ASCII process row is a normal display control.

**Actual Behavior:**

The row for PID 41775 showed /home/qa/work/\u8bd5\u7a0b 180, omitting \u6d4b and \u8fdb from the four-character name. The row for PID 41776 showed asciiproc 180 completely. The /proc records retained the full CJK name.

**Affected Workflow and User Impact:**

The process list misidentifies CJK-named processes, making them harder to distinguish and find by their complete names.

**Reproducibility:**
  Consistently reproducible

### BUG-004: Copy command line leaves the clipboard unchanged for a child process in tree view

**Environment and Preconditions:**

Pinned Task Manager on Ubuntu/Xorg with Show processes as tree enabled. A filtered parent bash process has direct child qa049treechild 600; both rows are visible, and the child process is alive.

**Steps to Reproduce:**

1. Start a bash parent that launches /home/qa/work/qa049treechild 600 and waits; enable Show processes as tree, filter for qa049tree and expand the parent.
2. Set clipboard text to QA049_PARENT_SENTINEL, right-click the parent row and select Copy command line; read the clipboard.
3. Set clipboard text to QA049_CHILD_SENTINEL, right-click the direct child row and select Copy command line; read the clipboard again.

**Expected Behavior:**

The selected child row's Copy command line action should replace the clipboard text with /home/qa/work/qa049treechild 600.

**Basis for Expected Behavior:**

The context menu labels the action Copy command line. The same action on its parent row copied the parent command in this session; upstream issue #86 and the later non-ancestor fix commit 7d2d45c describe a tree-view copy failure.

**Actual Behavior:**

The parent action replaced QA049_PARENT_SENTINEL with bash /home/qa/work/qa049treeparent.sh. The child action left QA049_CHILD_SENTINEL unchanged. The child row PID 58570 and Copy command line menu item were visible when targeted.

**Affected Workflow and User Impact:**

The user cannot copy this child process's command line from the tree view and must use a different path to obtain it.

**Reproducibility:**
  Consistently reproducible

### BUG-005: Status icon keeps the previous icon theme until Task Manager restarts

**Environment and Preconditions:**

Pinned Ubuntu/Xorg Task Manager with Show in notification area enabled, a visible XEmbed tray, and two test icon themes: QA049Red has a red circle icon and QA049Green has a green plus icon for org.xfce.taskmanager. The application is launched with XDG_DATA_HOME pointing to those themes and XDG_DATA_DIRS including its installed share directory.

**Steps to Reproduce:**

1. Place the supplied QA049Red and QA049Green theme index files and SVG icons under XDG_DATA_HOME/icons/<theme>/, enable /show-status-icon, and start a visible XEmbed tray.
2. Set org.gnome.desktop.interface icon-theme to QA049Red and launch the fixed Task Manager; confirm its tray icon is red.
3. With the same Task Manager PID still running, set the icon theme to QA049Green and compare the tray icon with the desktop application icon.
4. Restart Task Manager under QA049Green and check its tray icon; while that PID stays running, switch back to QA049Red and compare again.

**Expected Behavior:**

The visible Task Manager status icon should change to the current icon theme when the theme changes, without restarting the application.

**Basis for Expected Behavior:**

A fresh Task Manager process loads the current theme's icon; the desktop application icon updates on each theme change. Upstream non-ancestor commit 9d0818b adds a GtkIconTheme changed handler specifically to reapply this status icon.

**Actual Behavior:**

PID 73108 kept the red tray icon after the theme became green, while the desktop icon turned green. Restarted PID 73649 loaded a green tray icon. When the theme switched back to red without restarting PID 73649, its tray icon stayed green while the desktop icon turned red.

**Affected Workflow and User Impact:**

The tray icon remains visually out of sync with the selected icon theme until Task Manager restarts; users changing themes can be left with the old icon and its old contrast.

**Reproducibility:**
  Consistently reproducible

### BUG-006: Slovenian Settings leaves essential controls in English

**Environment and Preconditions:**

Pinned Task Manager on Ubuntu 22.04.3/Xorg with a test sl_SI.UTF-8 locale; launch with LANG=sl_SI.UTF-8, LANGUAGE=sl and the supplied LOCPATH. The installed binary SHA-256 is 0e576e8708dea4ae6ec8277f4e7a67c4bcabc44f30e2730519deadccf6c6466c.

**Steps to Reproduce:**

1. Start the fixed Task Manager under the supplied Slovenian locale and open the Settings dialog.
2. Compare the language of Keep in the notification area, Refresh rate (ms), and the dialog title with adjacent controls such as Pokaži drevo opravil.
3. Check the installed Slovenian message catalog and the later upstream translation for these strings.

**Expected Behavior:**

Settings controls needed to configure notification-area behavior and refresh rate should appear in Slovenian when the Slovenian locale is active.

**Basis for Expected Behavior:**

The same dialog translates adjacent controls, proving the locale is active. Upstream issue #89 identifies obsolete Slovenian translations; non-ancestor commit 5d8e130 supplies Slovenian text for the missing current Settings strings.

**Actual Behavior:**

PID 75699 displayed Task Manager Settings, General, Columns, Show legend, Refresh rate (ms), Keep in the notification area and Close in English, while adjacent options were Slovenian. The installed catalog retains older strings such as Hide into the notification area and omits these current strings.

**Affected Workflow and User Impact:**

A user operating in Slovenian cannot understand the notification-area and refresh settings in the selected language and may configure the keep-running behavior incorrectly.

**Reproducibility:**
  Consistently reproducible

### BUG-007: The process filter misses an accented name when searched in lowercase

**Environment and Preconditions:**

Pinned Xfce Task Manager build cd447f3d14056fef94d780d927f3ca179d1c5c95 on Ubuntu 22.04.3/Xorg, LANG=en_US.UTF-8, installed build. The app is open with its process filter visible. A live /bin/sleep process uses argv0 QA049ÄFILTER; a separate ASCII control uses argv0 QA049ASCII. Dependencies: libc6 2.35-0ubuntu3.18, GTK 3.24.33 and GLib 2.72.4.

**Steps to Reproduce:**

1. Start /bin/sleep 70 with argv0 QA049ÄFILTER, verify its PID and /proc/PID/cmdline, and enter QA049ÄFILTER in Task Manager’s top filter.
2. While that PID is still live, replace the filter with qa049äfilter and observe whether the same row remains.
3. As a control in the same fixed GUI, start /bin/sleep 25 with argv0 QA049ASCII and enter qa049ascii; compare its row with the accented-name result.

**Expected Behavior:**

The filter should find the live process when its name is entered with an equivalent lowercase accented letter, as it does for uppercase ASCII names entered in lowercase.

**Basis for Expected Behavior:**

The exact uppercase query and /proc prove the accented process exists and its label is readable. The lower-case ASCII control proves this filter is case-insensitive for ordinary ASCII names. The pinned filter implementation in source-code/process-tree-view.c lines 769–785 lowercases both sides with g_ascii_strdown, which does not apply Unicode case mapping.

**Actual Behavior:**

With exact filter QA049ÄFILTER, PID 89582 appeared as QA049ÄFILTER 70. Replacing the query with qa049äfilter left the table empty while the fixture was still live. With lowercase qa049ascii, the separate uppercase QA049ASCII process PID 91141 appeared as QA049ASCII 25.

**Affected Workflow and User Impact:**

A user searching for a running process whose name contains accented uppercase letters can miss it and wrongly conclude that the process is absent.

**Reproducibility:**
  Consistently reproducible

### BUG-008: Copy command line truncates invocations longer than 1023 bytes

**Environment and Preconditions:**

Pinned Xfce Task Manager cd447f3d14056fef94d780d927f3ca179d1c5c95 on Ubuntu 22.04.3/Xorg, installed build, with the filter visible and flat process view. A live Bash target PID 96120 has a normalized 1359-byte /proc/PID/cmdline ending END_OF_LONG_COMMAND_049; a separate short Bash control PID 96121 has a 51-byte command line. Dependencies: libc6 2.35-0ubuntu3.18, GTK 3.24.33 and GLib 2.72.4.

**Steps to Reproduce:**

1. Start a Bash process that remains alive with a command line exceeding 1023 bytes: bash -c "sleep 300 & wait" QA049LONG <1300 zero digits> END_OF_LONG_COMMAND_049. Verify its PID and full /proc/PID/cmdline.
2. Start a short control: bash -c "sleep 300 & wait" QA049SHORT CONTROL_END_049. Filter for QA049SHORT, select its PID row and press Ctrl+C. Compare the clipboard to its normalized /proc/PID/cmdline.
3. Filter for QA049LONG, select the live target PID row and press Ctrl+C. Compare the clipboard to its normalized /proc/PID/cmdline, especially the final marker.

**Expected Behavior:**

Copy command line should place the selected process’s complete command line, including trailing arguments, on the clipboard. Visual ellipsizing of the table cell should not truncate the copied data.

**Basis for Expected Behavior:**

The command explicitly promises to copy the command line. /proc/PID/cmdline provides the live process argument vector; the short control proves the GUI selection and clipboard path. Pinned source-code/task-manager-linux.c lines 127-145 reads only sizeof(Task.cmdline)-1 bytes, and source-code/process-tree-view.c lines 523-536 copies that raw model field.

**Actual Behavior:**

For PID 96121, the clipboard matched the complete 51-byte control command. For selected PID 96120, the clipboard was exactly the first 1023 bytes of the 1359-byte /proc command; 336 trailing bytes, including END_OF_LONG_COMMAND_049, were missing.

**Affected Workflow and User Impact:**

Copying a long process invocation silently omits trailing options, paths or file names, so users investigating or reproducing a process cannot obtain its actual command line from Task Manager.

**Reproducibility:**
  Consistently reproducible

### BUG-009: Shortened process label retains a parent directory that repeats the executable name

**Environment and Preconditions:**

Pinned Xfce Task Manager cd447f3d14056fef94d780d927f3ca179d1c5c95 on Ubuntu 22.04.3/Xorg, installed build, default shortened-command display, visible process filter and flat list. Two live /bin/sleep symlinks have comm QA049REPEAT and QA049CONTROL. Dependencies: libc6 2.35-0ubuntu3.18, GTK 3.24.33 and GLib 2.72.4.

**Steps to Reproduce:**

1. Create a symlink /home/qa/work/QA049REPEAT/inner/QA049REPEAT pointing to /bin/sleep and run it as /home/qa/work/QA049REPEAT/inner/QA049REPEAT 300. Verify its live PID, /proc/PID/comm and full /proc/PID/cmdline.
2. For a normal control, create /home/qa/work/ordinarydir/QA049CONTROL pointing to /bin/sleep and run /home/qa/work/ordinarydir/QA049CONTROL 300. The parent directory must not contain QA049CONTROL.
3. In the fixed GUI filter for QA049CONTROL, then QA049REPEAT, and compare the Task column labels while both processes are alive.

**Expected Behavior:**

With full-command-line display disabled, the absolute command paths should be shortened from their executable basename: QA049CONTROL 300 and QA049REPEAT 300.

**Basis for Expected Behavior:**

The fixed source-code/task-manager.c lines 176-185 explicitly says it shortens full paths to commands. The disjoint-directory control demonstrates the expected default display on the same GUI. /proc/PID/comm and cmdline establish that the target executable basename is QA049REPEAT; the first occurrence of that string in the parent directory is not the executable.

**Actual Behavior:**

The normal control PID 113401 appeared as QA049CONTROL 300, while the repeated-name target PID 113400 appeared as QA049REPEAT/inner/QA049REPEAT 300. The fixed pretty_cmdline implementation starts at the first g_strstr_len match for comm in the absolute path.

**Affected Workflow and User Impact:**

The process list can present a directory fragment as part of a shortened command label, making the process harder to identify and potentially confusing it with an executable path or a different process.

**Reproducibility:**
  Consistently reproducible

### BUG-010: An unmapped process UID is shown as the real nobody account

**Environment and Preconditions:**

Pinned Xfce Task Manager cd447f3d14056fef94d780d927f3ca179d1c5c95 on Ubuntu 22.04.3/Xorg, installed build. Show all processes and the UID column are enabled. A live /bin/sleep symlink runs as unmapped UID 123456, and a separate one runs as registered nobody UID 65534. Dependencies: libc6 2.35-0ubuntu3.18, GTK 3.24.33 and GLib 2.72.4.

**Steps to Reproduce:**

1. Confirm getent passwd 123456 has no result and getent passwd 65534 names nobody. Start two long enough /bin/sleep symlink fixtures, one via setpriv --reuid=123456 --regid=123456 and the other via setpriv --reuid=65534 --regid=65534.
2. Confirm both processes remain live and /proc/PID/status reports their distinct UIDs. Enable Show all processes and the UID column in the fixed Task Manager GUI.
3. Filter QA049UID to show both rows and compare the UID display for the unknown-UID process and the known nobody process.

**Expected Behavior:**

The owner field should distinguish a process running as unmapped UID 123456 from one owned by the real nobody account (UID 65534), for example by showing the unknown numeric UID.

**Basis for Expected Behavior:**

The UID column represents process ownership. /proc/PID/status confirms two different live owners, while the registered nobody process is a simultaneous normal lookup control. Pinned source-code/task-manager.c lines 595-605 returns the literal nobody name whenever getpwuid_r has no matching passwd entry.

**Actual Behavior:**

At 10:11:14 UTC, PID 114720 had UID 123456 and no passwd entry, but the fixed GUI showed nobody. PID 114721 had UID 65534 and a valid nobody entry and also showed nobody. Both rows were visible in the same screenshot.

**Affected Workflow and User Impact:**

An investigator can misidentify the owner of a process as the real nobody account and make incorrect process-management or security decisions.

**Reproducibility:**
  Consistently reproducible

### BUG-011: A newline in a process name makes its live RSS appear as zero

**Environment and Preconditions:**

Pinned Xfce Task Manager cd447f3d14056fef94d780d927f3ca179d1c5c95 on Ubuntu 22.04.3/Xorg, installed build. Two live symlinks point to /bin/sleep and run under UID 1001 with argument 120; one symlink basename is QA049STATNORMAL and the other contains a literal newline between QA049STAT and NAME. Dependencies: libc6 2.35-0ubuntu3.18, GTK 3.24.33 and GLib 2.72.4.

**Steps to Reproduce:**

1. Create and run two /bin/sleep symlinks with argument 120: /home/qa/work/qa049stat/QA049STATNORMAL and a pathname whose basename is QA049STAT followed by a literal newline and NAME.
2. While both PIDs are live, verify /proc/PID/comm bytes, the first line of /proc/PID/stat and VmRSS in /proc/PID/status. In the fixed GUI, filter QA049STAT to show the two process rows together.
3. Compare RSS and Group RSS values in the process list, then remove only the two fixture processes and clear the filter.

**Expected Behavior:**

Both live /bin/sleep processes should show nonzero resident memory matching their roughly 1 MiB /proc VmRSS values; an embedded newline in the process name should not zero resource metrics.

**Basis for Expected Behavior:**

The two PIDs ran the same executable under the same UID with the same argument. /proc/PID/status reported 1024 kB and 1044 kB VmRSS. Pinned source-code/task-manager-linux.c lines 194-287 reads only the first fgets line of /proc/PID/stat before parsing RSS, so the embedded newline ends the record early.

**Actual Behavior:**

Normal PID 118797 showed 1.0 MiB RSS and Group RSS in the pinned GUI. Newline-name PID 118798 showed 0 bytes in both columns despite 1044 kB VmRSS in /proc/PID/status. Its stat first line ended after '(QA049STAT'.

**Affected Workflow and User Impact:**

A running process can appear to use no resident memory, misleading resource investigations and process comparisons.

**Reproducibility:**
  Consistently reproducible

### BUG-012: The process total lags one refresh behind newly visible process rows

**Environment and Preconditions:**

Pinned Xfce Task Manager cd447f3d14056fef94d780d927f3ca179d1c5c95 on Ubuntu 22.04.3/Xorg, installed build. Set refresh interval to 5000 ms; launch 20 distinct /bin/sleep processes through a QA049BATCH symlink while the GUI process filter is QA049BATCH. Dependencies: libc6 2.35-0ubuntu3.18, GTK 3.24.33 and GLib 2.72.4.

**Steps to Reproduce:**

1. Set Task Manager's refresh interval to 5 seconds and filter the list for QA049BATCH; wait until the empty result and Processes baseline are stable.
2. Start 20 QA049BATCH /bin/sleep processes between refreshes. Keep all 20 alive for at least two refresh intervals and record their PIDs.
3. Observe the first GUI refresh that displays all 20 rows, then the next refresh, comparing the Processes status value while the same rows remain visible. Restore the original refresh setting and terminate only the fixture processes.

**Expected Behavior:**

The Processes total should include all newly visible live processes in the same refresh as their rows.

**Basis for Expected Behavior:**

The list and Processes label are two views of the same task population. Pinned main.c lines 130-188 calls xtm_task_manager_get_system_info before xtm_task_manager_update_model; task-manager.c lines 397-418 reads manager->tasks->len, so the label receives the preceding model snapshot. The exact 20-process change supplies a control against incidental process-count noise.

**Actual Behavior:**

Baseline had no QA049BATCH row and Processes: 261. At 10:47:32Z and 10:47:35Z all 20 new PIDs 122502-122521 were visible, but Processes stayed 266. At 10:47:39Z the same rows were still visible and Processes rose to 286, exactly 20 higher.

**Affected Workflow and User Impact:**

The total contradicts the current process list for one configured refresh interval, so users tracking rapid process creation or exit see a stale population count.

**Reproducibility:**
  Consistently reproducible

### BUG-013: A closed application window leaves a stale application name on its running process

**Environment and Preconditions:**

Pinned Xfce Task Manager cd447f3d14056fef94d780d927f3ca179d1c5c95 on Ubuntu 22.04.3/Xorg, installed build. A Python GTK process opens one window with application name QA049APP Visible Window, then hides the window while its main loop and PID remain alive. Dependencies: libc6 2.35-0ubuntu3.18, GTK 3.24.33 and GLib 2.72.4.

**Steps to Reproduce:**

1. Start a GTK application that sets its application name to QA049APP Visible Window, opens its only window and keeps its process alive after hiding that window.
2. In Task Manager's default shortened-command mode, filter QA049APP and record the process PID, application name and window while it is visible.
3. Hide the GTK window without exiting the process; wait for several Task Manager refreshes and compare the same PID's row and the X11 window list.
4. Temporarily enable Show full command lines, then restore its previous absent setting while the same PID remains live. Compare the row label before and after this forced model update.

**Expected Behavior:**

When the only associated application window closes, the still-running process row should stop showing the closed application's name and use its process command in the default display mode.

**Basis for Expected Behavior:**

Pinned app-manager.c removes Wnck applications on application-closed. Pinned task-manager.c derives the visible label from the application when present, otherwise from the process command, but updates that field only when the command changes or a model update is forced. The same PID under a forced update provides a direct display control.

**Actual Behavior:**

Before hiding, PID 124243 showed QA049APP Visible Window. At 10:57:00Z its X11 window was gone and the process remained live, yet the row still showed that application name. Enabling the full-command setting made the same row show python3 /home/qa/work/qa049app-lifecycle/qa049app_fixture.py; it remained the process command after the setting was reset.

**Affected Workflow and User Impact:**

A background process remains labeled as a closed application, so users can misidentify its current role and find it under a stale application-name filter.

**Reproducibility:**
  Consistently reproducible

### BUG-014: A process that drops to the current user remains labeled root and vanishes from My processes

**Environment and Preconditions:**

Pinned Xfce Task Manager cd447f3d14056fef94d780d927f3ca179d1c5c95 on Ubuntu 22.04.3/Xorg; installed build. The GUI runs as qa UID 1001. A temporary Python process starts as root, then calls setgid(1001) and setuid(1001) without exiting. Show all processes and UID column are enabled during the owner comparison. Dependencies: libc6 2.35-0ubuntu3.18, GTK 3.24.33 and GLib 2.72.4.

**Steps to Reproduce:**

1. Start a root Python fixture that waits 12 seconds, then drops effective and real UID/GID to qa (1001) while keeping the same PID alive.
2. With Show all processes and the UID column enabled, filter QA049UIDSWITCH and compare the row owner with /proc/PID/status before the drop.
3. After the fixture logs the UID change, compare /proc/PID/status and ps with the same GUI PID and UID column after several refreshes.
4. Disable Show all processes, retaining the filter and the live process, and observe whether the now qa-owned PID remains listed.

**Expected Behavior:**

The row owner should update from root to qa when the live process changes effective UID, and the process should be visible in qa's own-process view.

**Basis for Expected Behavior:**

The pinned Linux collector reads the process's current effective UID on each pass. /proc/PID/status and ps establish the new identity for the same live PID. The pinned model writes UID and username only when adding a task, while the process filter uses that cached UID.

**Actual Behavior:**

At 11:13:32Z PID 126791 had UID 0 in /proc and appeared as root in the GUI. At 11:13:45Z /proc/status showed UID 1001 for all UID fields and ps showed qa, but the GUI still displayed root. At 11:13:48Z the process remained alive as qa and disappeared when Show all processes was disabled.

**Affected Workflow and User Impact:**

The owner column becomes false after privilege changes and the new owner cannot locate their own running process under the default process-scope filter.

**Reproducibility:**
  Consistently reproducible

### BUG-015: System CPU reads about 75% while less than half the time is busy during I/O wait

**Environment and Preconditions:**

Pinned Xfce Task Manager cd447f3d14056fef94d780d927f3ca179d1c5c95 on Ubuntu 22.04.3/Xorg, eight-vCPU t3.2xlarge; installed build. Three yes processes and eight 4-KiB O_DSYNC writers produce a bounded 22-second mixed CPU/I/O load. Dependencies: libc6 2.35-0ubuntu3.18, GTK 3.24.33 and GLib 2.72.4.

**Steps to Reproduce:**

1. Capture the idle Task Manager CPU status and the first /proc/stat line as a baseline.
2. Start three CPU-burning yes processes and eight 4-KiB synchronous disk writers, each bounded to 22 seconds and at most 80 MiB.
3. During the stable load, capture the Task Manager CPU status and successive UTC-timed /proc/stat lines at roughly two-second intervals.
4. For each kernel interval, compare the fixed implementation's (user+nice+system) / (user+nice+system+idle) with non-wait busy / all /proc/stat CPU time, then stop the fixture and capture recovery.

**Expected Behavior:**

The system CPU busy reading should treat iowait as non-busy time in the full Linux CPU interval; it should not make a storage wait look like CPU execution.

**Basis for Expected Behavior:**

The complete /proc/stat counters preserve the actual interval. During load, iowait takes roughly 39-43% of total time. Pinned task-manager-linux.c reads only four counters and omits iowait from the denominator; main.c forwards that CPU value to the visible status.

**Actual Behavior:**

Nine consecutive load intervals yielded 74.1-77.8% by the pinned formula and 44.3-46.8% complete non-wait busy, with 38.8-43.0% iowait. The fixed GUI displayed 71%, 76% and 74% in inspected load frames, versus 7% before and 1% after the bounded fixture.

**Affected Workflow and User Impact:**

A user diagnosing a slow machine can infer CPU saturation from the Task Manager total when much of the interval is actually waiting for disk I/O.

**Reproducibility:**
  Consistently reproducible

### BUG-016: Repeated Ctrl+C command copies steadily increase Task Manager memory

**Environment and Preconditions:**

Pinned Xfce Task Manager cd447f3d14056fef94d780d927f3ca179d1c5c95 on Ubuntu 22.04.3/Xorg, fixed GUI PID 76679, installed build. Select a live process row; the 9000-copy test used PID 10321. Dependencies: libc6 2.35-0ubuntu3.18, GTK 3.24.33 and GLib 2.72.4.

**Steps to Reproduce:**

1. Select a live Task Manager process row and record the application's VmRSS from /proc/APP_PID/status; wait eight seconds to establish an idle baseline.
2. With the process row still selected, press Ctrl+C in three bounded batches of 1000, 3000 and 5000 repetitions, sampling the application's VmRSS after each batch and after another idle interval.
3. On the same running Task Manager, send 3000 Ctrl+V key events that do not invoke Copy command line; sample VmRSS before, after and following idle.

**Expected Behavior:**

Repeated copies of an unchanged process command should not allocate and retain a new GTK menu item on each keypress; after transient clipboard work, Task Manager memory should stabilize rather than rise with copy count.

**Basis for Expected Behavior:**

Pinned process-tree-view.c lines 707-713 constructs a fresh GtkMenuItem for each Ctrl+C, calls the copy callback and returns without destroying or unrefing it. The no-copy key-event control checks general keyboard-event overhead on the same live GUI.

**Actual Behavior:**

Task Manager VmRSS held at 51,040 KiB during idle, then reached 54,208 KiB after 1,000 Ctrl+C actions, 68,992 KiB after 4,000 and 93,544 KiB after 9,000. It stayed at 93,544 KiB after eight idle seconds. On the same GUI, 3,000 Ctrl+V control events caused no further RSS increase, including after idle.

**Affected Workflow and User Impact:**

Command copying in a long-running monitoring session progressively consumes Task Manager memory. This bounded run added about 42.5 MiB after 9,000 copies; smaller repeated use accumulates correspondingly less memory.

**Reproducibility:**
  Consistently reproducible

### BUG-017: Identify Window retains one X11 socket on every successful selection

**Environment and Preconditions:**

Xfce Task Manager pinned to cd447f3d14056fef94d780d927f3ca179d1c5c95, Ubuntu 22.04.3/Xorg, fixed GUI PID 76679, installed build. Use its Identify Window toolbar button to select the Task Manager's own window. Dependencies: libc6 2.35-0ubuntu3.18, GTK 3.24.33 and GLib 2.72.4.

**Steps to Reproduce:**

1. Record the live Task Manager process's FD count from /proc/APP_PID/fd.
2. As an event control, click an ordinary process-list location twenty times and count FDs again.
3. Click Identify Window, then click Task Manager's own window; repeat twenty times, counting FDs after every five selections and after five idle seconds. The resulting Task Manager row should highlight its own PID.

**Expected Behavior:**

Each completed Identify Window operation should release its temporary X11 display connection, so repeated selections should not leave one extra socket FD per operation.

**Basis for Expected Behavior:**

Pinned process-window.c lines 139-192 opens a fresh Display with XOpenDisplay during each Identify callback and does not call XCloseDisplay before returning. Twenty ordinary clicks on the same GUI offer a no-Identify event control.

**Actual Behavior:**

One pilot selection raised Task Manager FDs from 21 to 22. Twenty ordinary list clicks kept 22. Twenty more successful Identify selections raised the count to 27, 32, 37 and 42 after each group of five; it remained 42 after five idle seconds. The final FD list contains retained sockets, and the GUI remained responsive with its own PID highlighted.

**Affected Workflow and User Impact:**

A long-running Task Manager session spends one X11 connection and file descriptor on every window identification. The bounded run leaves 21 additional FDs; eventual FD-limit failures are a risk, not an observed result.

**Reproducibility:**
  Consistently reproducible

### BUG-018: Task Manager retains an outdated process icon after the window changes its icon

**Environment and Preconditions:**

Pinned Xfce Task Manager on Ubuntu 22.04.3/Xorg with Show application icons enabled. A live GTK fixture, PID 18934, initially sets a solid red window icon. Task Manager is sorted by descending PID so the fixture row is visible.

**Steps to Reproduce:**

1. Start `icon_change_fixture.py` and verify that its window and PID 18934 Task Manager row both display a red icon.
2. Create `/home/qa/work/change-icon`, causing the same live fixture window to change its icon to green without restarting or changing PID.
3. Wait for at least two Task Manager refreshes and compare the desktop Dock icon with the PID 18934 row.
4. Start a second fixture with `--green` and compare its new PID 19955 row as a green-icon control.

**Expected Behavior:**

With application icons enabled, the icon for a running process should reflect that application's current window icon after it changes, as a newly opened green-icon process does.

**Basis for Expected Behavior:**

The Settings dialog explicitly offers Show application icons. The desktop Dock updates its icon for the same live GTK window, while Task Manager correctly shows green for the new green-start process. These observations establish that green icon data is available and displayable.

**Actual Behavior:**

The original fixture's Dock icon turned green, but its Task Manager row at PID 18934 stayed red across two refreshes. A newly opened green-start fixture at PID 19955 displayed green in Task Manager while the original row remained red.

**Affected Workflow and User Impact:**

The process list gives stale visual identity for an application whose icon changes while running. Users relying on the icon to distinguish live applications see an outdated cue until the application is reopened. The observation is limited to this Xorg/GNOME fixture.

**Reproducibility:**
  Consistently reproducible

### BUG-019: Filtering cannot find text near the end of a long application window title

**Environment and Preconditions:**

Pinned Xfce Task Manager on Ubuntu 22.04.3/Xorg; live GTK long-title PID 25616 has a 1127-byte title beginning QA049LONGHEAD and ending QA049TAILXYZ. Short-title control PID 25617 also ends QA049TAILXYZ.

**Steps to Reproduce:**

1. Keep both supplied GTK title fixtures running.
2. Filter for QA049LONGHEAD and locate PID 25616.
3. Filter for QA049TAILXYZ and compare both live PIDs.

**Expected Behavior:**

Both processes with QA049TAILXYZ in their full application title appear.

**Basis for Expected Behavior:**

The filter finds the long title by its head and the short title by its tail; wmctrl confirms the full title of the live long-title PID. A 282-byte title previously matched its tail query.

**Actual Behavior:**

PID 25616 appears for the head query but disappears for the tail query. PID 25617 remains visible for the same tail query. Pinned App.name has a 1024-byte limit.

**Affected Workflow and User Impact:**

Users cannot find a running process by words near the end of a long application title.

**Reproducibility:**
  Consistently reproducible

### BUG-020: Kill confirmation remains orphaned when Task Manager is minimized

**Environment and Preconditions:**

Pinned Task Manager on Ubuntu 22.04.3/Xorg, PID 18418 and fixed installed build; a harmless live GTK fixture PID 19955 is selected.

**Steps to Reproduce:**

1. Press Shift+Delete on the selected fixture row; do not confirm Kill.
2. Inspect both X11 windows and WM_TRANSIENT_FOR.
3. Minimize the Task Manager main window and inspect the desktop.
4. Restore it, press Escape, and confirm the target process survives.

**Expected Behavior:**

The confirmation stays attached to its originating Task Manager window, including when it is minimized.

**Basis for Expected Behavior:**

The prompt concerns a PID selected from Task Manager. X11 WM_TRANSIENT_FOR is the standard dialog-parent relationship; a later upstream fix explicitly supplies this missing parent.

**Actual Behavior:**

The DIALOG window 0x00a0e979 had no WM_TRANSIENT_FOR. Minimizing the NORMAL Task Manager window 0x00a00007 left the Kill task dialog alone on the desktop. The target PID 19955 remained alive after Escape canceled the prompt.

**Affected Workflow and User Impact:**

The pending kill prompt can lose its visible association with the process list and target action context when Task Manager is minimized.

**Reproducibility:**
  Consistently reproducible

### BUG-021: A denied Terminate action clears the still-running process selection

**Environment and Preconditions:**

Pinned Xfce Task Manager on Ubuntu 22.04.3/Xorg as qa UID 1001, installed build. Show all processes and filter QA049ROOT2 are enabled. A root-owned harmless sleep fixture PID 30897 is the sole visible selected row.

**Steps to Reproduce:**

1. Right-click PID 30897, choose Terminate and confirm Yes; close the resulting permission error.
2. Observe whether the same still-live PID remains selected.
3. Right-click that same row, choose Stop, close its permission error, and compare the selection state.

**Expected Behavior:**

A failed signal action should keep the target selected, as the Stop failure does, so the user can inspect or retry it.

**Basis for Expected Behavior:**

Both actions fail with the same explicit privilege error and the same root process stays alive. Stop is a same-PID control that preserves the selection; the pinned callback unselects after Terminate/Kill without checking send_signal_to_pid success.

**Actual Behavior:**

After denied right-click Terminate, PID 30897 remained visible but lost its orange selection highlight. After denied right-click Stop on the same still-live PID, the orange highlight remained. Both error dialogs named PID 30897.

**Affected Workflow and User Impact:**

The user loses the selected process after a denied Terminate action, requiring another search or selection before inspecting or trying a permitted action.

**Reproducibility:**
  Consistently reproducible

### BUG-022: Escape closes Task Manager instead of clearing a populated process filter

**Environment and Preconditions:**

Fixed pin on Ubuntu 22.04.3/Xorg as qa UID 1001; installed build. The filter is visible and focused, /show-filter is explicitly true, and Task Manager window 0x00600007 belongs to PID 5950.

**Steps to Reproduce:**

1. Type QA049ESC into the process filter and click its clear icon. Confirm the same Task Manager window remains open with an empty filter.
2. Type QA049ESC into that same filter again, then press Escape once.
3. Check the Task Manager window list and desktop after the key press.

**Expected Behavior:**

Escape clears the populated filter and leaves Task Manager open, as the clear icon does.

**Basis for Expected Behavior:**

The pinned filter-focused Escape branch explicitly calls gtk_entry_set_text(entry, "") when SHOW_FILTER is true; the same window's clear icon demonstrates the clear-and-stay behavior. Upstream issue #30 also names clear-if-needed, close-otherwise semantics.

**Actual Behavior:**

Clicking the clear icon emptied the filter and retained window 0x00600007 PID 5950. After retyping QA049ESC, one Escape removed that window from wmctrl; /show-filter still read true. The application closed instead of staying open with an empty filter.

**Affected Workflow and User Impact:**

Clearing a search by keyboard unexpectedly closes the monitor, interrupting process inspection and requiring a relaunch.

**Reproducibility:**
  Consistently reproducible

### BUG-023: Identify Window gives no visible result when the process filter excludes its target

- Environment and Preconditions:
  Fixed build cd447f3d14056fef94d780d927f3ca179d1c5c95. Fixed GUI PID 76679 and X11 window 0x00800007, process filter visible, same Task Manager window used as the target in both cases.

- Steps to Reproduce:
  1. Clear filter and click Identify window, then the Task Manager window; record selection. Set filter QA049NO_MATCH_999, repeat the same button/window clicks and record whether PID 76679 is revealed or selected.
  2. Observed normal control: Control-before/control-after screenshots demonstrate that the same button, target window and PID work with the filter empty.

- Expected Behavior:
  Identify Window should reveal the identified process or explain that the current filter hides it.

- Basis for Expected Behavior:
  The identical target window is selected correctly with an empty filter, proving the action and window-to-PID association work.

- Actual Behavior:
  The unfiltered control selected the Task Manager PID 76679. With QA049NO_MATCH_999, the table stayed empty before and after identifying the same window; no result or explanation appeared.

- Affected Workflow and User Impact:
  A valid visible window appears impossible to locate in the task list and the user receives no explanation.

- Reproducibility:
  Consistently reproducible
