# Bug QA Report

## Basic Information

**Software Under Test:** AuthPass

**Software Version:** 1.9.13+167 in pinned pubspec.yaml; source commit 50f5d63f8a11d3800b09c33b9af6a7e89ee60793; installed build

**Shared Test Environment:** Ubuntu 22.04.3 LTS, kernel 5.15.0-100-generic, x86_64, Xorg 1920x1080, en_US.UTF-8 command locale. Guest system zone Asia/Hong_Kong (+08:00 observed). Test command TZ override was UTC. KeePassXC 2.6.6 used for KDBX controls.

## Bug List

### BUG-001: Renaming an edited Password duplicates and reveals its value

**Environment and Preconditions:**

AuthPass at pinned commit 50f5d63f8a11d3800b09c33b9af6a7e89ee60793 on the Ubuntu 22.04.3/Xorg test desktop. Use the disposable local fixtures and values named below.

**Steps to Reproduce:**

1. Open the saved Baseline entry with Password BasePass-42 in SYS020Primary.kdbx.
2. Edit Password to RenamedPass-83 and click User to leave the field.
3. Use the Password menu to rename it RenamedSecret, then Save and inspect the KDBX with KeePassXC.

**Expected Behavior:**

The field rename should move the edited secret to RenamedSecret and leave the default Password empty and protected.

**Basis for Expected Behavior:**

The field-rename command is expected to change the field identity without retaining an exposed duplicate of a protected secret.

**Actual Behavior:**

Before Save, Password displayed RenamedPass-83 in clear text beside a masked RenamedSecret. KeePassXC read RenamedPass-83 from both saved attributes.

**Affected Workflow and User Impact:**

The renamed secret is duplicated in the saved entry and exposed in clear text during editing.

**Reproducibility:**
  Consistently reproducible

### BUG-002: Empty-password KDBX does not open or show a rejection

**Environment and Preconditions:**

AuthPass at pinned commit 50f5d63f8a11d3800b09c33b9af6a7e89ee60793 on the Ubuntu 22.04.3/Xorg test desktop. Use the disposable local fixtures and values named below.

**Steps to Reproduce:**

1. Create G006EmptyPassword.kdbx with an explicitly empty password in KeePassXC CLI; verify KeePassXC opens it with an empty input.
2. Select that file in AuthPass, leave Password empty, click Continue, and wait five seconds after the spinner clears.
3. Submit WrongPass-01 on the same screen as an error-display control.

**Expected Behavior:**

The valid empty password should unlock the file, or the UI should clearly reject the submission.

**Basis for Expected Behavior:**

KeePassXC successfully opens the exact empty-password fixture; AuthPass's wrong-password response shows that this screen can display a rejection.

**Actual Behavior:**

AuthPass stayed on Credentials without an error after the empty submission. WrongPass-01 produced the red Invalid password message.

**Affected Workflow and User Impact:**

The tested empty-password file cannot be opened through this flow, and the user receives no explanation for the failed attempt.

**Reproducibility:**
  Consistently reproducible

### BUG-003: Leaving an untouched new entry adds a blank draft to the list

**Environment and Preconditions:**

AuthPass at pinned commit 50f5d63f8a11d3800b09c33b9af6a7e89ee60793 on the Ubuntu 22.04.3/Xorg test desktop. Use the disposable local fixtures and values named below. The named baseline was saved and Save was disabled before Add Entry.

**Steps to Reproduce:**

1. In SYS020Primary.kdbx, save the named Baseline entry and confirm its single entry row and disabled Save control.
2. Click the bottom-left plus button, leave the new (no title) details untouched, and press Back without Save.
3. Inspect the entry list and save control.

**Expected Behavior:**

An untouched, unsaved new entry should leave the entry list and clean save state unchanged.

**Basis for Expected Behavior:**

The saved baseline screenshot shows only Baseline entry and a disabled Save control; leaving an untouched draft should retain that clean state.

**Actual Behavior:**

After Back, a new (no title) entry appeared above Baseline entry and the toolbar Save icon was active, whereas Save had been disabled immediately before Add Entry.

**Affected Workflow and User Impact:**

An untouched draft changes the working list and save state, requiring the user to deal with an unintended blank entry.

**Reproducibility:**
  Consistently reproducible

### BUG-004: AuthPass TOTP field is invisible to KeePassXC after saving

**Environment and Preconditions:**

Pinned AuthPass commit 50f5d63f8a11d3800b09c33b9af6a7e89ee60793 on Ubuntu 22.04.3/Xorg with a disposable local PersonalPasswords.kdbx containing Group289/TitleFirst289. KeePassXC 2.6.6 and nonsecret test key JBSWY3DPEHPK3PXP are available. This check uses direct key entry, not QR scanning or cloud sync.

**Steps to Reproduce:**

1. Open TitleFirst289 in AuthPass. Click Add Field > One-Time Password (Time-Based), enter JBSWY3DPEHPK3PXP, confirm and Save the local KDBX.
2. In KeePassXC CLI, open that KDBX and run show -s -a OTPAuth and show -t for Group289/TitleFirst289.
3. For a control, export the same KDBX as XML, change only this entry's String Key from OTPAuth to otp, import it as a separate KDBX, and run show -t for the same entry.

**Expected Behavior:**

The saved time-based key is usable as a TOTP in KeePassXC, or is stored under its recognized otp attribute.

**Basis for Expected Behavior:**

AuthPass labels this as a time-based OTP field. The source issue and PR describe the conventional otp attribute, and the single-key-change control proves KeePassXC can consume this URI under otp.

**Actual Behavior:**

AuthPass showed a live six-digit token, but the saved field was OTPAuth=otpauth://totp?secret=JBSWY3DPEHPK3PXP&algorithm=SHA1&digits=6&period=30. KeePassXC reported that the entry has no TOTP. After changing only the field key to otp in a control KDBX, KeePassXC generated a six-digit token.

**Affected Workflow and User Impact:**

The local KDBX can be opened by KeePassXC, but the time-based code created through this AuthPass field is unavailable there.

**Reproducibility:**
  Consistently reproducible

### BUG-005: Saved entry history exceeds its configured 20-revision limit

**Environment and Preconditions:**

AuthPass 1.9.13+167 at commit 50f5d63f8a11d3800b09c33b9af6a7e89ee60793 on Ubuntu 22.04.3/Xorg. The disposable local KDBX has one entry, no history revisions, and HistoryMaxItems=20; KeePassXC 2.6.6 opens and exports it.

**Steps to Reproduce:**

1. Open the baseline KDBX in the fixed AuthPass GUI and verify the entry has no history in the KeePassXC XML export.
2. Change the entry Title repeatedly, committing each change with entry Save. Save the vault at checkpoints and after the final edit, then inspect the saved history.
3. Open the saved KDBX in KeePassXC and export its XML; compare HistoryMaxItems, History children and historical Title values with the baseline.

**Expected Behavior:**

The saved entry retains no more than the database's configured 20 history revisions.

**Basis for Expected Behavior:**

The KDBX's own HistoryMaxItems metadata is 20 in both baseline and final files; a retention limit is meaningful only if the saved history obeys it.

**Actual Behavior:**

KeePassXC independently opened and exported the final file. Its XML has HistoryMaxItems=20 but 25 History children, including 22 distinct historical Title values; the current Title is Verified27.

**Affected Workflow and User Impact:**

The saved database retains revisions beyond its configured count limit, increasing stored entry history instead of bounding it.

**Reproducibility:**
  Consistently reproducible

### BUG-006: Conflict merge promotes an incoming history revision into a live entry

**Environment and Preconditions:**

AuthPass 1.9.13+167 at commit 50f5d63f8a11d3800b09c33b9af6a7e89ee60793 on Ubuntu 22.04.3/Xorg with a disposable anonymous loopback WebDAV KDBX. AuthPass holds an older copy while KeePassXC adds HistoryIncoming020 and one User-field history revision to the remote copy.

**Steps to Reproduce:**

1. Open the older WebDAV vault in AuthPass, then use KeePassXC to add and revise HistoryIncoming020 on the origin; preserve both before and remote-before-merge files.
2. Edit an existing entry locally in AuthPass and Save, causing a 412 conflict, remote GET and one-change merge. In this run the subsequent PUT remained in flight; close AuthPass normally with Alt+F4, then confirm the server recorded HTTP 204 and a 1578-byte origin file before reading it back.
3. Read the completed merged file with KeePassXC and inspect live UUIDs independently. Repeat the conflict with a separate incoming entry that has no history; after the same normal GUI close, confirm HTTP 204 and the 1562-byte control file, then compare readability and live UUIDs.

**Expected Behavior:**

The incoming entry appears once in the live group, its earlier revision remains only in History, and the merged KDBX stays readable.

**Basis for Expected Behavior:**

The remote-before-merge file has no duplicate live UUID. A history revision is a prior version of one entry; the matched no-history conflict preserves one live incoming entry and produces a KeePassXC-readable file.

**Actual Behavior:**

The 1578-byte history-bearing merged file contains two live HistoryIncoming020 records with UUID 4a89fe62-18db-4ef2-977e-3a48a16cc921. KeePassXC rejects it with 'History element in history entry'. The no-history merged control opens and has one incoming live entry.

**Affected Workflow and User Impact:**

A normal conflict resolution can write a malformed vault that another KDBX client cannot open, and exposes a prior entry revision as a duplicate current entry.

**Reproducibility:**
  Consistently reproducible
