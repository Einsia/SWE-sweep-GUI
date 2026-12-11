# Bug QA Report

## Basic Information

- Software Under Test: Git Cola
- Software Version: 4.19.0 (f2108bb2b317de67d07febe89be2128ce1e25020)
- Shared Test Environment: Ubuntu 22.04.3 LTS, x86_64, GNOME/Xorg :0, Python 3.10.12, Qt 5.15.3, PyQt 5.15.6, Git 2.34.1.


## Bug List

### BUG-001: Image-to-text switching clips diff lines beneath the numbered gutter until focus

- Environment and Preconditions:
  Git Cola 4.19.0 is open on a repository with modified image.png and text.txt. Show line numbers is checked and a numbered gutter is visible in the text diff.

- Steps to Reproduce:
  1. Select image.png to display its image comparison.
  2. Select text.txt and inspect its diff before focusing the text pane.
  3. Click the text pane and compare the same lines.

- Expected Behavior:
  The complete start of each diff line should be readable immediately after the switch, with the numbered gutter beside it.

- Basis for Expected Behavior:
  The text diff should render without losing content when Git Cola changes from image to text mode.

- Actual Behavior:
  The numbered gutter appeared, but the immediate diff showed clipped fragments including 'e 2 baseline text' and 'e 2 CHANGED text'. After focusing the pane, the lines began '-line 2 baseline text' and '+line 2 CHANGED text'.

- Affected Workflow and User Impact:
  The reviewer cannot read the left edge of changed lines until clicking inside the diff pane.

- Reproducibility:
  Consistently reproducible

### BUG-002: Opening a Git-unsafe repository returns silently to the previous repository

- Environment and Preconditions:
  Git Cola 4.19.0 is open on /home/qa/work/sys018-bulk. The requested /home/qa/work/sys018-unsafe repository is owned by root; git status as the qa user reports fatal: detected dubious ownership.

- Steps to Reproduce:
  1. Choose File > Open in Git Cola.
  2. Enter /home/qa/work/sys018-unsafe in the directory chooser and press Return.

- Expected Behavior:
  Show an Error Opening Repository dialog that explains the rejected repository.

- Basis for Expected Behavior:
  The open action has failed because Git rejects the repository's ownership; the user needs visible failure feedback rather than a silent return.

- Actual Behavior:
  The chooser closed with no error dialog, and the main window remained on sys018-bulk. The same File > Open route successfully changed the window to the qa-owned sys018-safe repository.

- Affected Workflow and User Impact:
  The user receives no visible reason for the failed open and cannot distinguish rejection from an ignored action.

- Reproducibility:
  Consistently reproducible

### BUG-003: Skip Current Patch runs continue and leaves a conflicted patch pending

- Environment and Preconditions:
  Git Cola 4.19.0 is open on a two-message git am series. The first patch conflicts with a master change, Applying Patch is visible, and .git/rebase-apply/next is 1.

- Steps to Reproduce:
  1. Open File > Patches while the first patch is conflicted.
  2. Click Skip Current Patch.

- Expected Behavior:
  Skip the conflicting first patch and advance the pending series to its second message.

- Basis for Expected Behavior:
  The command is labelled Skip Current Patch; git am --skip is the Git operation that skips the current patch.

- Actual Behavior:
  Git Cola displayed Failed to commit and continue applying patches and reported that git am --continue returned exit status 128. The patch index remained 1. On the same fixture, git am --skip applied the second patch and finished the session; second.txt contained series second.

- Affected Workflow and User Impact:
  The GUI Skip command could not bypass the conflict, so the user could not continue the series through that control.

- Reproducibility:
  Consistently reproducible

### BUG-004: SVG image comparison blurs small text when enlarged to the display size

- Environment and Preconditions:
  Pinned Git Cola 4.19.0 on Ubuntu 22.04.3/Xorg. A repository has a modified viewBox-only 118x118 vector-detail.svg. Its baseline contains CHECKSUM: 8C3F and the working copy changes that one character to CHECKSUM: 8C4F.

- Steps to Reproduce:
  1. Create the repository and SVG from the included fixture, commit the baseline, then change 8C3F to 8C4F.
  2. Open the repository in Git Cola and select modified vector-detail.svg in the status list.
  3. Use the side-by-side image comparison at Zoom to Fit and inspect the small checksum text and fine lines in both panes.

- Expected Behavior:
  The enlarged vector text and fine lines remain sharp enough to compare the one-character checksum change at the displayed size.

- Basis for Expected Behavior:
  SVG defines scalable vector graphics. The exact same before and after SVGs render with sharp text and lines when the installed QtSvg renderer draws them directly at 472x472 pixels. The image comparison is meant to let a reviewer inspect the changed image content.

- Actual Behavior:
  In Git Cola, both enlarged image panes display blocky, blurred text and lines. The 8C3F versus 8C4F checksum character is visibly harder to distinguish than in the 472x472 QtSvg control renders of the same files. The diff remained in this state when recaptured later without changing the files.

- Affected Workflow and User Impact:
  Reviewing small text and fine details in SVG image changes is impaired at Zoom to Fit. No mistaken approval or downstream data loss was observed.

- Reproducibility:
  Consistently reproducible

### BUG-005: Retrying a conflicting merge leaves the default commit summary blank

- Environment and Preconditions:
  Git Cola 4.19.0 on Ubuntu 22.04.3/Xorg with PyQt5 5.15.6 and Git 2.34.1. A disposable repository has main and side branches that edit the same line of conflict.txt differently. The check exercises the actual Git Cola Qt application model and MergeBranch/AbortMerge commands.

- Steps to Reproduce:
  1. Create the two-branch conflicting repository as in the included fixture and initialize the Git Cola application context and main model for it.
  2. Invoke MergeBranch for side. Confirm the merge conflicts and the commit summary becomes "Merge branch 'side'".
  3. Accept Abort Merge, then update the Git Cola model. Confirm the conflict is gone and the commit summary is blank.
  4. Invoke MergeBranch for side again and inspect the new MERGE_MSG and the model commit summary.

- Expected Behavior:
  The second merge creates the same default merge message and restores "Merge branch 'side'" to the commit summary, as the first merge did.

- Basis for Expected Behavior:
  Git writes a new .git/MERGE_MSG for the retry. Git Cola populated the default summary from that file on the first identical conflict; retrying the same merge should present that message again.

- Actual Behavior:
  The second merge recreated MERGE_HEAD and MERGE_MSG, and conflict.txt was unmerged, but Git Cola model.commitmsg remained empty. Its cached _auto_commitmsg still held "Merge branch 'side'", so the new message was not loaded.

- Affected Workflow and User Impact:
  A user resolving the retried merge must reconstruct the missing default summary manually before committing. No accidental commit or data loss was observed.

- Reproducibility:
  Consistently reproducible

### BUG-006: The commit summary field silently removes a leading issue-number hash

- Environment and Preconditions:
  Git Cola 4.19.0 on Ubuntu 22.04.3/Xorg with PyQt5 5.15.6. The default Git comment character is #. A disposable repository contains staged issue.txt. This check uses the real Git Cola Qt commit summary widget. A second disposable repository was tested with commit.cleanup=whitespace.

- Steps to Reproduce:
  1. Open the Git Cola CommitSummaryLineEdit widget in an application context for the repository.
  2. Type the exact proposed summary #123 fix using Qt key events and allow the queued text-change handler to run.
  3. Read the summary field, then clear it and type ordinary fix as a widget control.
  4. As a Git behavior control, commit the staged file with git commit -m "#123 fix" and read the resulting subject with git log -1 --format=%s.
  5. Repeat the Qt widget entry with commit.cleanup=whitespace and #456 whitespace; compare with a Git CLI commit of that exact subject.

- Expected Behavior:
  The field keeps #123 fix, a valid Git commit subject, so the leading issue identifier can be committed as entered.

- Basis for Expected Behavior:
  The same Git 2.34.1 repository accepted git commit -m "#123 fix" and stored exactly #123 fix as the commit subject. The summary field is for the author's commit subject.

- Actual Behavior:
  After the Qt text-change event, the Git Cola field contained 123 fix. The ordinary fix control remained unchanged. The Git CLI control committed and retrieved #123 fix intact. With commit.cleanup=whitespace, the same widget changed #456 whitespace to 456 whitespace, while Git stored #456 whitespace.

- Affected Workflow and User Impact:
  A commit convention that starts with #<issue> cannot be entered through this field without silently losing the issue prefix.

- Reproducibility:
  Consistently reproducible

### BUG-007: Ignoring untracked submodule files also hides a committed submodule revision change

- Environment and Preconditions:
  Git Cola 4.19.0 on Ubuntu 22.04.3/Xorg with Git 2.34.1. A disposable superproject has a local submodule named module. The superproject records module's first commit, while module itself is at a second commit changing tracked.txt. The superproject sets diff.ignoreSubmodules=untracked. This check uses the installed Git Cola status model and Status Qt widget.

- Steps to Reproduce:
  1. Initialize a local source repository, commit tracked.txt with first, then initialize a superproject and add that source as module using git -c protocol.file.allow=always submodule add. Commit the superproject.
  2. In module, change tracked.txt to second and commit it, leaving the superproject's recorded submodule pointer at the first commit.
  3. In the superproject set git config diff.ignoreSubmodules none. Refresh Git Cola's Status widget and compare git diff --raw and git status --short; observe Modified / module.
  4. Change only the setting to git config diff.ignoreSubmodules untracked, refresh the same installed Status widget, and compare the Git CLI output and Modified section. As an additional control, set all and compare again.

- Expected Behavior:
  With untracked selected, only untracked contents inside the submodule are ignored; the committed submodule pointer change remains visible as Modified / module, matching Git's diff and status.

- Basis for Expected Behavior:
  For the exact fixture, Git 2.34.1 reports M module through git diff --raw and git status --short under both none and untracked. It hides the change under all, demonstrating the setting's distinct meaning.

- Actual Behavior:
  The installed Status widget listed Modified / module under none. Under untracked the Modified section disappeared, although Git still reported M module and the submodule HEAD differed from the superproject's recorded pointer. Under all, both Git and Git Cola hid the change.

- Affected Workflow and User Impact:
  A reviewer using untracked-only submodule filtering cannot see a committed submodule revision change in Git Cola's Modified list. Staging and committing that change were not attempted.

- Reproducibility:
  Consistently reproducible

### BUG-008: A submodule path containing parentheses is truncated in the Submodules list

- Environment and Preconditions:
  Git Cola 4.19.0 on Ubuntu 22.04.3/Xorg with Git 2.34.1. A disposable superproject contains two committed local submodules from the same source repository, named plain and module(test). This check uses the installed Git Cola Submodules Qt tree.

- Steps to Reproduce:
  1. Initialize a local source repository and commit tracked.txt.
  2. Initialize a superproject, add the source twice with git -c protocol.file.allow=always submodule add <source> plain and git -c protocol.file.allow=always submodule add <source> 'module(test)', then commit the superproject.
  3. Check git submodule status and .gitmodules for both exact names; display the installed Git Cola Submodules Qt tree and read each label and its associated item path.

- Expected Behavior:
  Both entries retain their registered directory names, plain and module(test), in the Submodules list and item paths.

- Basis for Expected Behavior:
  The same repository's git submodule status and .gitmodules name the directories plain and module(test). These are the paths Git registered and uses for the two submodules.

- Actual Behavior:
  The installed Submodules tree showed plain correctly but displayed module(test) as modul. Its item path was also modul. The fixed application parser assigned the remainder test) (heads/main to the description field.

- Affected Workflow and User Impact:
  A user cannot identify the parenthesized submodule by its correct name in this list, and the item points at the wrong path.

- Reproducibility:
  Consistently reproducible

### BUG-009: Search preview and Edit truncate a filename containing a colon

- Environment and Preconditions:
  Git Cola 4.19.0 on Ubuntu 22.04.3/Xorg with Git 2.34.1. A disposable repository tracks plain.txt and part:name.txt; each contains needle. The check uses the installed Search Qt component.

- Steps to Reproduce:
  1. Create and commit plain.txt and part:name.txt with needle on line 1; verify git grep -n needle lists both full filenames.
  2. Open the Git Cola Search component for that repository and search for needle.
  3. Select the plain.txt result, request preview and Edit, and note their target arguments.
  4. Select the part:name.txt result and request the same preview and Edit actions; inspect the arguments at their dispatch boundaries.

- Expected Behavior:
  Search preview and Edit target part:name.txt at line 1, as shown by Git and by the Search result line.

- Basis for Expected Behavior:
  Git permits a colon in a tracked filename and git grep -n needle returns the complete part:name.txt:1 result. The same Git Cola search actions target plain.txt correctly.

- Actual Behavior:
  The result pane displays part:name.txt:1:needle in part:name.txt, but preview receives filename part and line number name.txt; Edit dispatch receives [part] and line_number=name.txt. The plain.txt control passes the correct path and line.

- Affected Workflow and User Impact:
  A matching file with a colon in its name cannot be opened from Search through the preview/Edit target path. No external editor launch or error dialog was observed.

- Reproducibility:
  Consistently reproducible

### BUG-010: DAG changed-file list truncates a filename containing a tab

- Environment and Preconditions:
  Git Cola 4.19.0 on Ubuntu 22.04.3/Xorg with Git 2.34.1. A disposable commit adds plain.txt and a tracked file named part<TAB>name.txt, where <TAB> is a literal tab. This checks the installed DAG FileWidget Qt component.

- Steps to Reproduce:
  1. Create and commit both files in a disposable repository.
  2. Confirm git ls-files -z and git show <commit> --format= --numstat --no-renames -z contain the complete tab-containing filename.
  3. Load that commit into the installed DAG changed-file widget and inspect the displayed filenames and stored row paths.

- Expected Behavior:
  The DAG changed-file row identifies part<TAB>name.txt in full, as Git does and as the normal plain.txt row does.

- Basis for Expected Behavior:
  Git accepts the literal-tab filename in its index. The NUL-delimited git show result retains the full path; the DAG changed-file list is meant to identify files changed in that commit.

- Actual Behavior:
  The fixed widget displayed and stored only part for the tab-containing file. It displayed and stored plain.txt correctly in the same commit.

- Affected Workflow and User Impact:
  The DAG changed-file list points at a nonmatching path for the affected file.

- Reproducibility:
  Consistently reproducible

### BUG-011: Cherry-Pick history selection is empty in a SHA-256 repository

- Environment and Preconditions:
  Git Cola 4.19.0 on Ubuntu 22.04.3/Xorg with Git 2.34.1. Two disposable repositories each contain one commit; one uses SHA-1 and one uses Git SHA-256 object format.

- Steps to Reproduce:
  1. Initialize a repository with git init --object-format=sha256, configure an author and make one commit.
  2. Verify git log --pretty=oneline lists its 64-digit commit and the fixed Git Cola model identifies object_format=sha256 and oid_len=64.
  3. Invoke Git Cola's Cherry-Pick command and inspect the commit list passed to its selection dialog.
  4. Repeat with an otherwise identical SHA-1 repository as a control.

- Expected Behavior:
  The SHA-256 repository's commit is supplied to the Cherry-Pick selector, as the SHA-1 commit is in the control.

- Basis for Expected Behavior:
  Git accepts and lists the SHA-256 commit, and the fixed Git Cola model explicitly recognizes SHA-256 object format and 64-digit object IDs.

- Actual Behavior:
  The fixed Cherry-Pick command supplied an empty commit and summary list for SHA-256. The same command supplied the SHA-1 control commit and summary.

- Affected Workflow and User Impact:
  The Cherry-Pick selection path cannot offer existing commits in a valid SHA-256 repository. The dialog call was intercepted, so no rendered dialog or cherry-pick result was observed.

- Reproducibility:
  Consistently reproducible

### BUG-012: Create Branch fetches despite the Fetch Tracking Branch option being unchecked

- Environment and Preconditions:
  Git Cola 4.19.0 on Ubuntu 22.04.3/Xorg with Git 2.34.1. A disposable clone has stale origin/main at commit A; its test local bare remote has newer commit B. Create Branch is set to Tracking branch, with Fetch Tracking Branch and Checkout After Creation unchecked.

- Steps to Reproduce:
  1. Create a local bare remote and seed commit A, then clone it; verify the clone's origin/main is A.
  2. Push commit B from the seed repository, and verify the clone's origin/main is still A.
  3. In the installed Create Branch dialog select Tracking branch, origin/main, name topic, and clear Fetch Tracking Branch and Checkout After Creation.
  4. Invoke Create Branch, wait for completion, then read origin/main and topic with git rev-parse in the clone.

- Expected Behavior:
  The unchecked fetch option leaves the clone's origin/main at A and creates topic from that already fetched revision.

- Basis for Expected Behavior:
  The dialog explicitly offers Fetch Tracking Branch as an optional checkbox. Before the action, the local remote-tracking ref was confirmed at A while the remote had B. The fixed dialog getopts() records that boolean; the thread fetches for tracking revisions without consulting it. A matching same-build checked-fetch normal control now completes the ordinary fetch/create workflow.

- Actual Behavior:
  Despite the unchecked option, origin/main moved from A to B and topic was created at B after the real Create Branch action.

- Affected Workflow and User Impact:
  Disabling fetch does not prevent a remote update and changes the commit selected for the new branch.

- Reproducibility:
  Consistently reproducible

### BUG-013: Add to exclusions fails to ignore an exact filename containing a semicolon

- Environment and Preconditions:
  Git Cola 4.19.0 on Ubuntu 22.04.3/Xorg with Git 2.34.1. A disposable repository contains untracked plain.txt and part;name.txt. The installed Add to exclusions dialog uses Ignore exact filename and Add to .gitignore.

- Steps to Reproduce:
  1. Select plain.txt, use Add to exclusions with the default exact-filename mode, and verify git check-ignore -v plain.txt succeeds.
  2. Select part;name.txt in the same repository and open the same dialog; verify its field shows /part;name.txt.
  3. Click Add, inspect .gitignore, and run git check-ignore -v -- part;name.txt plus git status --short.

- Expected Behavior:
  The exact-filename action writes a rule that ignores part;name.txt, matching the selected path.

- Basis for Expected Behavior:
  Git accepts semicolons in filenames. The dialog identifies its action as Ignore exact filename, and the plain.txt control writes a rule that Git matches.

- Actual Behavior:
  The dialog wrote /part and name.txt as separate lines rather than /part;name.txt. Git did not ignore part;name.txt, which remained untracked; the plain.txt control succeeded.

- Affected Workflow and User Impact:
  The selected file remains visible as untracked, and unintended ignore rules are added. This was measured only in a disposable local repository.

- Reproducibility:
  Consistently reproducible

### BUG-014: Clone computes the wrong destination name for a root-level SCP URL

- Environment and Preconditions:
  Git Cola 4.19.0 on Ubuntu 22.04.3/Xorg with Git 2.34.1. A test local bare repository is addressed by root-level SCP URL qa@example.invalid:repo.git through Git URL rewriting, without external SSH.

- Steps to Reproduce:
  1. Use Git url.insteadOf to map qa@example.invalid: to the test local bare-repository parent; clone qa@example.invalid:repo.git without specifying a target directory and note Git creates repo.
  2. Enter qa@example.invalid:repo.git in the installed Git Cola Clone dialog, choose a parent directory, and inspect the destination emitted to its clone task.
  3. As a dialog parsing control, repeat with qa@example.invalid:team/repo.git.

- Expected Behavior:
  The root-level SCP URL produces destination repo, matching Git and the nested SCP URL control.

- Basis for Expected Behavior:
  The real Git clone control uses the same valid SCP URL syntax and creates repo. The fixed Clone dialog itself chooses repo for an otherwise equivalent nested SCP URL.

- Actual Behavior:
  The fixed dialog emitted destination qa@example.invalid:repo for the root-level URL, but repo for the nested URL.

- Affected Workflow and User Impact:
  The suggested clone directory includes a user/host fragment and differs from the expected repository name. The Git Cola clone task was intercepted, so no Git Cola-created directory is claimed.

- Reproducibility:
  Consistently reproducible

### BUG-015: DAG changed-file list is empty for a range starting at the root commit

- Environment and Preconditions:
  Git Cola 4.19.0 on Ubuntu 22.04.3/Xorg with Git 2.34.1. A disposable linear repository has three commits, each adding a separate file. This check uses the installed DAG FileWidget Qt component.

- Steps to Reproduce:
  1. Create commits 1, 2 and 3 adding file1.txt, file2.txt and file3.txt respectively.
  2. Select commits 1 and 2 as a range in the installed DAG changed-file widget; inspect its file rows.
  3. Verify git diff <commit1> <commit2> --name-only lists file2.txt and that <commit1>~ is not a valid revision.
  4. As a control, select commits 2 and 3 in the same widget and inspect its file rows.

- Expected Behavior:
  A selected root-to-second range shows changed files rather than an empty list.

- Basis for Expected Behavior:
  Git confirms the selected real commits differ. The same DAG widget lists changed files for a non-root two-commit selection.

- Actual Behavior:
  The fixed widget returned no file rows for root-to-second. Git rejected root~ as an unknown revision; the non-root control displayed file2.txt and file3.txt.

- Affected Workflow and User Impact:
  Users inspecting a DAG range beginning with the initial commit cannot see its changed-file list.

- Reproducibility:
  Consistently reproducible

### BUG-016: Apply Patches preview omits the source commit ID of a SHA-256 patch

- Environment and Preconditions:
  Git Cola 4.19.0 on Ubuntu 22.04.3/Xorg with Git 2.34.1. Separate SHA-1 and SHA-256 repositories each contain one commit; git format-patch --root generated a patch for each.

- Steps to Reproduce:
  1. Create a SHA-256 repository with one commit and generate a patch using git format-patch --root -1 --stdout; verify the first From line contains its 64-digit commit ID.
  2. Load the patch into the installed Apply Patches dialog and select its row; inspect the commit ID in the preview header.
  3. Repeat in a separate clean SHA-1 process using the same dialog path as a control.

- Expected Behavior:
  The SHA-256 patch preview displays its source commit ID, as the SHA-1 patch preview does.

- Basis for Expected Behavior:
  The valid Git-generated patch contains the complete source commit ID. The same installed preview shows the SHA-1 control ID.

- Actual Behavior:
  The SHA-256 patch preview displayed its author, summary and diff but its Object ID field was empty; the SHA-1 control displayed the exact commit ID.

- Affected Workflow and User Impact:
  A user reviewing a SHA-256 patch cannot see or copy its source commit ID from this preview. The patch itself was not applied.

- Reproducibility:
  Consistently reproducible

### BUG-017: Browse export erases an existing destination when its source branch is gone

- Environment and Preconditions:
  Git Cola 4.19.0 on Ubuntu 22.04.3/Xorg with Git 2.34.1. A repository has doc.txt on feature; an open Browse model retains feature, which is then deleted. The export destination already contains valuable existing content.

- Steps to Reproduce:
  1. Open the repository in Browse at feature and select doc.txt. Prepare an existing destination file with valuable existing content.
  2. Delete the feature ref outside the browser, leaving its displayed source stale; verify git cat-file blob feature:doc.txt now fails.
  3. Invoke Browse SaveBlob for that source and destination; inspect the error and destination bytes.
  4. As a control, repeat the same SaveBlob command with a valid feature ref and a separate existing target.

- Expected Behavior:
  When Git cannot read the selected source, the export reports an error and leaves the existing destination intact.

- Basis for Expected Behavior:
  The source read failed. An unsuccessful save should not destroy unrelated existing target content; the valid-source control demonstrates the intended replacement path.

- Actual Behavior:
  Git cat-file returned 128 for the stale feature ref and Git Cola reported Error Saving File, but the destination was truncated from valuable existing content to zero bytes. The valid-source control wrote feature version successfully.

- Affected Workflow and User Impact:
  An export attempted from a stale Browse view can destroy the contents of an existing destination file.

- Reproducibility:
  Consistently reproducible

### BUG-018: Amend components corrupt prefilled author and summary when the author name contains ####

- Environment and Preconditions:
  Git Cola 4.19.0 on Ubuntu 22.04.3/Xorg with Git 2.34.1. A repository contains a commit by QA #### Name <qa@example.invalid> with subject Actual subject. A normal-author commit is available as a control.

- Steps to Reproduce:
  1. Create a commit whose Git author name is QA #### Name and subject is Actual subject; confirm both with git log.
  2. Activate the installed AmendMode directly and inspect model author/message plus the CommitMessageEditor summary getter.
  3. Read a normal-author commit through the same installed parser as a control.

- Expected Behavior:
  The AmendMode model and editor prefill preserve QA #### Name <qa@example.invalid> and Actual subject exactly as Git stored them.

- Basis for Expected Behavior:
  The author name and subject are valid Git commit metadata, and the normal-author control is loaded correctly.

- Actual Behavior:
  The installed AmendMode model author became "QA ", its message became "Name <qa@example.invalid>####Actual subject", and the editor summary getter returned " Name <qa@example.invalid>####Actual subject". The same installed parser returned the correct normal author and subject for the control commit.

- Affected Workflow and User Impact:
  Corrupted author and summary values enter the amend draft model/editor and can affect subsequent editing. No amend commit was submitted, and no resulting commit corruption was observed.

- Reproducibility:
  Consistently reproducible

### BUG-019: Save As Tarball/Zip confirms a file was saved after output creation fails

- Environment and Preconditions:
  Git Cola 4.19.0 at the fixed f2108bb2 commit on Ubuntu 22.04.3/Xorg, Python 3.10.12, PyQt 5.15.6 and Git 2.34.1. A fresh SHA-1 repository contains one committed 16-byte README.txt at commit 470ff0b586a16ded0cc1361cafc5851fc2f4ce85. The target archive and its parent do not exist; control.tar.gz is absent under an existing parent.

- Steps to Reproduce:
  1. Open the fresh repository in the pinned Git Cola desktop and choose File > Save As Tarball/Zip.
  2. In the real Save Archive dialog, choose tar.gz and set the new filename to /home/qa/work/sys018-archive-save-v1/missing-parent/target.tar.gz. Leave the missing-parent directory absent and click Save once.
  3. Record the ordered modal titles/text and check whether the target archive or parent was created.
  4. Open the same dialog on the unchanged commit, choose /home/qa/work/sys018-archive-save-v1/control.tar.gz under the existing root, click Save once, and inspect its archive members and README bytes.

- Expected Behavior:
  Report the output-open error without claiming File Saved; no target archive can exist when its parent is absent. The valid control should create a readable archive.

- Basis for Expected Behavior:
  The application's File Saved confirmation states that the named archive was written. A missing parent makes Python's output open fail before writing; the same dialog and commit successfully produce the control archive.

- Actual Behavior:
  Clicking Save for the target raised an Error modal with Archive exception and FileNotFoundError for the target path. After that modal closed, Git Cola displayed File Saved, although the target file and its parent remained absent. The control under an existing parent displayed File Saved and created a valid archive containing control/README.txt with the committed 16-byte content.

- Affected Workflow and User Impact:
  A user can believe an archive backup or export succeeded although no file was created. No later reliance on the false confirmation was observed.

- Reproducibility:
  Consistently reproducible

### BUG-020: Bulk staging unexpectedly selects other untracked files for the next action

- Environment and Preconditions:
  Fixed Git Cola 4.19.0 desktop; fresh repository with exactly five untracked files a,b,c,d,e.

- Steps to Reproduce:
  1. Select only a,b,c and invoke Stage Selected.
  2. Inspect the remaining Untracked selection, then invoke its real Stage Selected context action without selecting new rows.

- Expected Behavior:
  Completing an action on a,b,c should not silently expand the selection to multiple previously unselected files.

- Basis for Expected Behavior:
  Selection identifies the next action targets. The test starts with only a,b,c selected and later observes both additional files staged.

- Actual Behavior:
  After the first action d and e were both highlighted. The second real Stage Selected action staged both; the Git index contained all five files.

- Affected Workflow and User Impact:
  The automatic selection change affects the actual subsequent staging target. No commit, loss or hidden unhighlighted action is claimed.

- Reproducibility:
  Consistently reproducible

### BUG-021: Push and Create Branch split a valid slash-named remote into incorrect arguments

- Environment and Preconditions:
  Fixed Git Cola 4.19.0; disposable local bare remote team/fork, upstream team/fork/main, no remote named team.

- Steps to Reproduce:
  1. In the installed Create Branch dialog choose team/fork/main, Tracking and Fetch enabled, and create topic.
  2. Inspect the real worker outcome; compare with the recorded ordinary origin/main checked-Fetch control.
  3. Use the captured real Branches action arguments team and fork/main with the installed Push handler; compare its origin/main control.

- Expected Behavior:
  These actions should preserve the registered remote name team/fork and branch main.

- Basis for Expected Behavior:
  Git accepts the configured remote and tracking ref. Correct Git commands and the same installed handler with an ordinary remote succeed.

- Actual Behavior:
  Create Branch fetched nonexistent team, returned status 128 and left topic absent. The later installed Push handler returned exit 1 for team,fork/main with a refspec error; origin,main returned 0.

- Affected Workflow and User Impact:
  Branch creation and the captured Push command fail for a valid local remote configuration. No network push or unseen error-dialog behavior is claimed.

- Reproducibility:
  Consistently reproducible
