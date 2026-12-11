# Bug QA Report

## Basic Information

- Software Under Test: Thorium Reader
- Software Version: 3.4.1-alpha.1; pinned commit 346f83fb8a3ff62f7f3bb26feeec496ac62fec8e; installed build
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic, x86_64, GNOME 42.9 on Xorg at 1920 x 1080, en_US.UTF-8 command locale. The guest system timezone was sampled as Asia/Hong_Kong (+08:00); the GNOME session timezone was not directly sampled, though the visible clock had an approximately +08:00 offset. VM commands used a TZ=UTC override.

## Bug List

### BUG-001: Recovery check moves keyboard focus to the Settings dialog

- Environment and Preconditions: The fixed Thorium Reader library window is open on Ubuntu/Xorg. Open Settings, then Storage. Recovery initially shows the Check for recoverable publications button.

- Steps to Reproduce:

  1. Use Tab until the Recovery check button has the visible keyboard focus outline.
  2. Press Enter, wait for the check to complete, and inspect the focus outline.

- Expected Behavior: The Recovery action may update its label and result, but keyboard focus should remain on its actionable button for a subsequent check.

- Basis for Expected Behavior: The source issue #3591 reports that Enter or Space on this button incorrectly moves focus to the whole modal. Keeping focus on the updated active button follows the keyboard interaction expectation for an action that remains available.

- Actual Behavior: Before Enter, the Recovery button had the focus outline. After Enter, Thorium displayed No recoverable publications were found and changed the button to Check again, but the blue focus outline enclosed the entire Settings dialog instead of the button. The check itself completed as a normal control.

- Affected Workflow and User Impact: A keyboard user must navigate back to the Recovery button to repeat the check.

- Reproducibility: Consistently reproducible

### BUG-002: Search conflates Swedish words with distinct diacritic letters

- Environment and Preconditions: The fixed Thorium 3.4.1-alpha.1 desktop reader has accent-search.epub open. Its page contains apa, äpa, öra, and ora as separate words.

- Steps to Reproduce:

  1. Open the reader search field and submit apa with Enter; inspect the count and highlights.
  2. Replace the query with äpa, submit with Enter, and compare the same page.
  3. Repeat with ora and öra as a second control pair.

- Expected Behavior: Search for apa should match only apa, and search for äpa should match only äpa; Swedish ä and ö are distinct letters rather than interchangeable spellings of a and o.

- Basis for Expected Behavior: Source issue #3524 explicitly identifies Swedish false matches when base letters and their diacritic variants are conflated. The fixture contains both spellings on the same page, so the exact spelling is observable.

- Actual Behavior: apa and äpa each returned 2 matches, highlighting both apa and äpa. Likewise, ora and öra each returned 2 matches and highlighted both ora and öra. The search field accepted the distinct queries and the publication remained readable.

- Affected Workflow and User Impact: A reader searching for one Swedish spelling receives irrelevant hits from a different word. The tested behavior covers these two pairs in this EPUB only.

- Reproducibility: Consistently reproducible

### BUG-003: Storage settings remain English with French selected

- Environment and Preconditions: The fixed Thorium 3.4.1-alpha.1 library GUI is open on Ubuntu/Xorg. The Settings > General language selector shows Français (French). No external storage directory is configured.

- Steps to Reproduce:

  1. Open Settings and confirm the General page displays Français (French) and translated labels such as Choix de la langue.
  2. Select Storage in the same Settings dialog and inspect the configuration and recovery controls.

- Expected Behavior: The Storage workflow's labels, warnings, and buttons should use the selected French interface language.

- Basis for Expected Behavior: Issue #3533 lists the Storage labels and action strings as not localized. In the same dialog, Thorium visibly translates General settings and library navigation under the selected French language.

- Actual Behavior: General showed French labels, but Storage displayed English text including This feature is currently in beta testing, Locations, Configuration, Add external storage directory, and Recovery. The Storage controls were available; the failure was their language.

- Affected Workflow and User Impact: A French-language user needs English to understand the external storage explanation, configuration action, and recovery controls.

- Reproducibility: Consistently reproducible

### BUG-004: Author CSS cannot remove dotted underline from title-bearing abbreviation

- Environment and Preconditions: The fixed Thorium 3.4.1-alpha.1 desktop reader has imported abbr-style.epub. Its chapter contains abbr { text-decoration: none; }, a title-bearing <abbr>WHO</abbr>, and a plain WHO control.

- Steps to Reproduce:

  1. Import abbr-style.epub into the Thorium library and open Abbreviation Style Probe.
  2. Wait for the page to load; compare WHO in the sentence Before WHO after with the plain WHO in Control WHO without title.

- Expected Behavior: The author CSS should remove text decoration from the abbreviation, leaving it without an underline like the plain control.

- Basis for Expected Behavior: Issue #3575 identifies the dotted underline despite the publication CSS. The EPUB fixture explicitly sets text-decoration: none for abbr; author CSS should govern this decoration.

- Actual Behavior: The title-bearing WHO had a dotted underline beneath all three letters, while the plain WHO control had no underline. The book content otherwise rendered normally.

- Affected Workflow and User Impact: A book author cannot suppress this abbreviation cue using the tested CSS rule, so readers see decoration the publication did not request.

- Reproducibility: Consistently reproducible

### BUG-005: Scrollable layout clips the top of an absolutely centered EPUB cover

- Environment and Preconditions: Thorium 3.4.1-alpha.1 at the fixed commit on Ubuntu/Xorg. Import absolute-cover.epub, whose labeled two-color cover uses an absolutely positioned image with top: 50% and translateY(-50%).

- Steps to Reproduce:

  1. Open the imported EPUB and advance to its cover image page.
  2. Use Aa > Display to select Paginated and confirm that both labeled halves are visible.
  3. Select Scrollable, then scroll upward over the page to try to reveal the top half.

- Expected Behavior: The full cover image should remain accessible in either layout mode.

- Basis for Expected Behavior: Issue #3408 reports the same absolute-centering pattern and clipping in Scrollable mode. In this fixed build, Paginated mode displays the complete same image, establishing the content control; the clipped part remains unreachable by upward scrolling.

- Actual Behavior: Paginated mode showed the green TOP HALF and orange BOTTOM HALF. Scrollable mode showed the orange half and only a narrow green strip; eight upward wheel steps did not reveal the missing green region.

- Affected Workflow and User Impact: Readers choosing Scrollable layout lose part of the book cover and cannot recover it with normal upward scrolling in this tested EPUB.

- Reproducibility: Consistently reproducible

### BUG-006: An empty EPUB pagebreak marker adds vertical space between paragraphs

- Environment and Preconditions: Thorium 3.4.1-alpha.1 at fixed commit 346f83fb8a3ff62f7f3bb26feeec496ac62fec8e on Ubuntu/Xorg. Import pagebreak-span.epub from issue #3334 and pagebreak-no-span-control.epub, which removes only its empty doc-pagebreak span from the content page; the OPF identifier and title differ for separate import.

- Steps to Reproduce:

  1. Open pagebreak-span.epub and advance to the page showing Foo and Bar.
  2. Open pagebreak-no-span-control.epub and advance to its page showing Foo and Bar.
  3. Compare the vertical position of Bar relative to Foo at the same reader window geometry.

- Expected Behavior: The empty pagebreak marker should not add visible vertical space between the two paragraphs.

- Basis for Expected Behavior: Issue #3334 describes extra space caused by this pagebreak span. The no-span EPUB displays the same paragraph text at ordinary spacing in the fixed reader.

- Actual Behavior: Foo begins at about the same y position in both reader windows. Bar appears around y=410 with the marker and around y=392 without it, an approximately 18-pixel increase in vertical gap.

- Affected Workflow and User Impact: Page-number markers in EPUB text can introduce unintended blank space and disrupt the reading layout.

- Reproducibility: Consistently reproducible

### BUG-007: About Publication Accessibility headings skip level four

- Environment and Preconditions: Thorium 3.4.1-alpha.1 at commit 346f83fb8a3ff62f7f3bb26feeec496ac62fec8e on Ubuntu/Xorg. Import a11y-heading-probe.epub, whose OPF includes schema:accessibilitySummary; the Community Garden EPUB without that metadata is a branch control.

- Steps to Reproduce:

  1. Open Accessibility Heading Probe and its About Publication panel.
  2. Expand Accessibility / More information so the accessibility-summary child heading appears.
  3. Inspect the included fixed-commit JSX files for the parent and child heading tags.

- Expected Behavior: An Accessibility section at heading level three should use level four for its direct subheadings.

- Basis for Expected Behavior: Issue #3353 reports skipped heading levels in this panel. The imported metadata triggers the child headings; fixed-commit JSX establishes their semantic tags.

- Actual Behavior: The panel renders the accessibility summary under Accessibility. publicationInfoContent.tsx uses <h3> for the Accessibility parent, while PublicationInfoA11y2.tsx uses <h5> for the summary and other children, skipping <h4>.

- Affected Workflow and User Impact: A screen reader heading list can imply an omitted intermediate section.

- Reproducibility: Consistently reproducible

### BUG-008: Inactive reader history buttons remain in the Tab sequence

- Environment and Preconditions: Thorium 3.4.1-alpha.1 at commit 346f83fb8a3ff62f7f3bb26feeec496ac62fec8e on Ubuntu/Xorg. Open a11y-heading-probe.epub; its chapter has no in-text links. Do not follow a link. The history Back and Forward buttons at bottom left appear gray.

- Steps to Reproduce:

  1. Close any About Publication modal with Escape and confirm the controlled reader window is active.
  2. Press Tab through the reader controls, observing the two gray history buttons near the bottom left.
  3. Compare focus before those buttons, on each button, and on the following green reading-finished button.

- Expected Behavior: Inactive history buttons with no link navigation available should be omitted from keyboard Tab order.

- Basis for Expected Behavior: Issue #3110 identifies the two visually disabled link-history controls as misleading when no in-text link has been followed. The fixture contains no link and the buttons are gray.

- Actual Behavior: The two gray bottom-left buttons receive focus outlines on consecutive Tab steps 12 and 13. Step 14 focuses the following green active control; the window title stays on the controlled reader throughout.

- Affected Workflow and User Impact: Keyboard users must traverse two unavailable history actions, which can suggest that a link-navigation result exists.

- Reproducibility: Consistently reproducible

### BUG-009: Reader Display settings lose their heading when docked

- Environment and Preconditions: Thorium Reader 3.4.1-alpha.1 at fixed commit 346f83fb8a3ff62f7f3bb26feeec496ac62fec8e on Ubuntu/Xorg; Community Garden EPUB is open in its reader window.

- Steps to Reproduce:

  1. Open Community Garden and select Aa > Display in modal mode.
  2. Note the Display title and Theme subsection, then dock the panel on the left.
  3. Compare the docked panel and inspect ReaderSettings.tsx at the pinned commit for the semantic heading tags.

- Expected Behavior: The Display section should retain a heading in docked mode, and its Theme subsection should follow its parent heading level without skipping a level.

- Basis for Expected Behavior: Issue #3562 describes the modal/docked heading mismatch. In the pinned source TabTitle renders h2 only outside docked mode, while Theme renders h4 in either mode.

- Actual Behavior: Modal mode visibly shows Affichage above Theme; docked mode replaces the title/tabs with a selector and has no Display heading. The fixed JSX renders TabTitle only when not docked, as h2, while Theme is h4 in both modes.

- Affected Workflow and User Impact: Heading navigation lacks the Display section title in docked mode and skips a heading level in modal mode, weakening orientation for keyboard and assistive technology users. No screen-reader speech was recorded.

- Reproducibility: Consistently reproducible

### BUG-010: Selecting docked Reader Preferences by mouse sends Tab to page start

- Environment and Preconditions: Thorium Reader 3.4.1-alpha.1 at fixed commit 346f83fb8a3ff62f7f3bb26feeec496ac62fec8e on Ubuntu/Xorg; Community Garden is open and Aa settings are docked left with the section selector on Display.

- Steps to Reproduce:

  1. Open Community Garden, choose Aa > Display, and dock settings on the left.
  2. Open the section dropdown, click Preferences, then press Tab once.
  3. Compare with choosing Display in the same dropdown and pressing Tab.

- Expected Behavior: After changing a docked settings section, keyboard focus should remain in that settings area so Tab can continue to its controls.

- Basis for Expected Behavior: Issue #3023 reports focus returning to the top root after selecting an item from this pull-down list. The fixed GUI has the same dropdown; same-control Display selections establish the local focus expectation.

- Actual Behavior: After clicking Preferences, the next Tab revealed/focused the page-start Aller au contenu skip link. A second mouse Preferences selection produced the same result. Preferences content itself rendered successfully.

- Affected Workflow and User Impact: A user mixing mouse and keyboard to change docked settings loses their place and must traverse back from the top of the reader to continue editing Preferences.

- Reproducibility: Consistently reproducible

### BUG-011: Fixed-layout EPUB is incorrectly described as visually adjustable

- Environment and Preconditions: Thorium 3.4.1-alpha.1 at fixed commit 346f83fb8a3ff62f7f3bb26feeec496ac62fec8e on Ubuntu/Xorg, with French UI. Import fxl-a11y-probe.epub, which declares pre-paginated layout and a viewport but not displayTransformability; a11y-heading-probe.epub is its reflowable source control.

- Steps to Reproduce:

  1. Import fxl-a11y-probe.epub and confirm its Library card says EPUB (FXL).
  2. Open About Publication and inspect the Accessibility summary under Lisibilite.
  3. Open the reflowable source EPUB's About panel, then inspect the included fixed-commit PublicationInfoA11y2.tsx conditional.

- Expected Behavior: A fixed-layout publication without display-transformability metadata should state that its appearance cannot be modified, as specified by issue #3517's EPUB accessibility display-guide reference.

- Basis for Expected Behavior: Issue #3517 identifies the is_fixed_layout branch as using the modifiable key contrary to the display guide. The controlled OPF and Library EPUB (FXL) badge establish the fixed-layout precondition.

- Actual Behavior: The FXL About panel states 'L'affichage peut etre adapte' ('appearance can be adapted'). The same reflowable source lacks that affirmative line. Pinned JSX uses the modifiable compact/descriptive keys when is_fixed_layout is true.

- Affected Workflow and User Impact: A reader checking accessibility information can wrongly conclude that the fixed-layout book supports visual appearance adjustments. The observation concerns this metadata statement, not a measured screen-reader announcement.

- Reproducibility: Consistently reproducible

### BUG-012: Audio speed menu hides slower rates when the player is near the top

- Environment and Preconditions: Thorium Reader 3.4.1-alpha.1, commit 346f83fb8a3ff62f7f3bb26feeec496ac62fec8e, on Ubuntu/Xorg at 1920x1080. Import the supplied Audio Menu Position Probe EPUB and its Flow Control variant; both contain the same 14-second audio, while Flow Control adds a 320px blank XHTML element before it.

- Steps to Reproduce:

  1. Open Audio Menu Position Probe and wait for the audio player to load near the top of the page.
  2. Open the player's three-dot menu, choose Playback speed, then scroll upward inside the speed menu five times.
  3. Open Audio Menu Position Flow Control, whose player sits lower, and open its Playback speed menu; scroll the menu to its top.

- Expected Behavior: The slower 0.25x and 0.5x rates should remain visible or reachable regardless of the player's vertical position.

- Basis for Expected Behavior: Pre-pin issue #3581 describes the same position-dependent clipping and expected menu placement. The lower-positioned control exposes both options in the same fixed reader.

- Actual Behavior: With the player near the top, the menu begins at Normal at the reader content boundary; 0.25x and 0.5x are absent even after five upward menu scroll steps. With the player lower, the menu top displays Options, 0.25x, 0.5x and 0.75x.

- Affected Workflow and User Impact: The observed near-top placement prevents choosing slower audio playback rates through this menu.

- Reproducibility: Consistently reproducible

### BUG-013: General Settings title stays in French after switching the interface to English

- Environment and Preconditions: Thorium Reader 3.4.1-alpha.1, commit 346f83fb8a3ff62f7f3bb26feeec496ac62fec8e, Ubuntu/Xorg at 1920x1080. Set the interface language to French, then open Library Settings > Général.

- Steps to Reproduce:

  1. With Général open, choose English from Choix de la langue.
  2. Inspect the dialog title and the other labels without leaving the tab.
  3. Open Appearance and return to General.

- Expected Behavior: The dialog title should change to General as soon as the other Settings labels change to English.

- Basis for Expected Behavior: Issue #3672 states this transition contract; on the pinned GUI, the same title updates after switching tabs.

- Actual Behavior: Immediately after choosing English, the sidebar and controls read English but the title still reads Général. After visiting Appearance and returning, it reads General.

- Affected Workflow and User Impact: The stale title leaves the open Settings view partly localized until the user changes tabs.

- Reproducibility: Consistently reproducible

### BUG-014: Annotation import file filter remains English in a French interface

- Environment and Preconditions: Thorium Reader 3.4.1-alpha.1, commit 346f83fb8a3ff62f7f3bb26feeec496ac62fec8e. Set the UI language to French and use the annotation-set import action for a publication. The native file-chooser filter was observed in the fixed program.

- Steps to Reproduce:

  1. Set Library Settings > General > Language to Français.
  2. From a publication, invoke Import Annotations to open the native file chooser.
  3. Inspect the .annotation file-format filter label; in pinned src/main/redux/sagas/note.ts, inspect the name passed to dialog.showOpenDialog.

- Expected Behavior: The annotation format filter should be localized for the French UI.

- Basis for Expected Behavior: The French application UI supplies localized action labels, while the import filter name is supplied by Thorium rather than by the operating system. The target and French UI control were captured from the same running build.

- Actual Behavior: With French selected in the fixed Thorium library, the native annotation import chooser displayed the application-supplied filter 'Readium Annotation Set (.annotation)' in English. The library's import action and surrounding UI were French.

- Affected Workflow and User Impact: French-language users encounter an English format label while selecting an annotation file.

- Reproducibility: Consistently reproducible

### BUG-015: Focused notification text cannot activate its copy and expand actions by keyboard

- Environment and Preconditions: Thorium Reader 3.4.1-alpha.1, commit 346f83fb8a3ff62f7f3bb26feeec496ac62fec8e. Display a non-system notification toast and focus its message text. The keyboard and pointer paths were observed in the fixed program.

- Steps to Reproduce:

  1. Display a toast and Tab to its message text (the pinned p has tabIndex=0).
  2. Press Enter; compare with clicking the message with a pointer.
  3. Inspect pinned Toast.tsx: the p copies only in onClick, the parent expands only in onClick, and neither has a key activation handler.

- Expected Behavior: The focused notification's copy and expand actions should be operable by keyboard or offered through a labeled button.

- Basis for Expected Behavior: The toast text has tabindex=0 and is presented as an actionable copy/expand target. Keyboard activation should perform the same action as pointer activation on that focused target.

- Actual Behavior: A real import-error toast was focused. Enter left its text collapsed and the clipboard empty; clicking the same toast text expanded it and copied the full message to the clipboard.

- Affected Workflow and User Impact: Keyboard users cannot copy or expand the notification message through its focused text target.

- Reproducibility: Consistently reproducible

### BUG-016: Visible Mark as read button is hidden from the accessibility tree

- Environment and Preconditions: Thorium Reader 3.4.1-alpha.1, commit 346f83fb8a3ff62f7f3bb26feeec496ac62fec8e. A non-fullscreen reader has reached an ending location so the footer renders Mark as read. The rendered DOM and accessibility tree were observed in the fixed program.

- Steps to Reproduce:

  1. Open a publication, navigate to its end, and inspect the footer's Mark as read action.
  2. In pinned ReaderFooter.tsx, follow the non-fullscreen track_reading_wrapper div and its aria-hidden attribute to the conditional isEnding button.
  3. Compare the button's translated title with its ancestor's accessibility-tree exclusion.

- Expected Behavior: A visible Mark as read button should be exposed to assistive technology with its translated name.

- Basis for Expected Behavior: A visible actionable button must be exposed to the accessibility tree with its name. The fixed renderer's DOM and accessibility tree establish the violated semantic contract directly.

- Actual Behavior: The fixed reader rendered a visible 25 x 30 px 'Mark as read' button in the footer, but its ancestor had aria-hidden=true and the captured accessibility tree omitted that button while listing nearby controls.

- Affected Workflow and User Impact: Screen-reader users cannot discover the visible end-of-book completion button through button navigation.

- Reproducibility: Consistently reproducible

### BUG-017: Audiobook M4A entry misses the audio-player classification fallback

- Environment and Preconditions: Thorium Reader 3.4.1-alpha.1, commit 346f83fb8a3ff62f7f3bb26feeec496ac62fec8e. In the pinned navigator, use an Audiobook RDFType and reading-order chapter.m4a with TypeLink video/mp4; fixture 4093-audio-classifier.json gives exact fields and controls.

- Steps to Reproduce:

  1. Inspect the pinned location.ts isAudio predicate for an Audiobook publication.
  2. Evaluate its exact extension and MIME checks against chapter.m4a with video/mp4, then chapter.M4A with video/mp4.
  3. Compare chapter.mp4 with video/mp4 and chapter.m4a with explicit audio/mp4 in the same input matrix.

- Expected Behavior: An audiobook's audio-only M4A entry should be classified as audio even when its TypeLink is missing or mislabeled, as the MP4 extension fallback already does.

- Basis for Expected Behavior: Identical audio bytes and audiobook manifests differing only in media filename extension should enter the same audio-player workflow. The .mp4 control confirms that Thorium can play this media in the intended player.

- Actual Behavior: Thorium opened the .m4a audiobook as a generic embedded media page with browser video controls. The same MP4 audio bytes under .mp4 opened in Thorium's audiobook player with chapter and speed controls.

- Affected Workflow and User Impact: Such M4A audiobook entries bypass the audio-player branch.

- Reproducibility: Consistently reproducible

### BUG-018: Schema-valid annotation with an unknown selector is dropped before import confirmation

- Environment and Preconditions: Thorium Reader 3.4.1-alpha.1 at pinned commit 346f83fb8a3ff62f7f3bb26feeec496ac62fec8e. Import into the supplied Arabic Search Fixture, whose spine href is OEBPS/chapter.xhtml. Use fixtures/3882-unsupported.annotation, a complete set accepted by the pinned schema; source and publication identifier are matched.

- Steps to Reproduce:

  1. Validate 3882-unsupported.annotation and 3882-supported-control.annotation against the pinned annotation-set schema.
  2. In pinned main/redux/sagas/note.ts, trace the all-spine-source check and selector guard for the unsupported-only item.
  3. Compare the same annotation with a CssSelector added, then inspect 3882-mixed.annotation to see one unsupported item alongside a supported one.

- Expected Behavior: A valid note with an unknown selector should reach import confirmation and preserve its original target; locator-dependent rendering can remain unavailable.

- Basis for Expected Behavior: A valid annotation target with an unfamiliar selector should be retained or surfaced for user resolution, rather than silently dropped. Matched source publication and supported-selector control isolate the selector condition.

- Actual Behavior: Importing the schema-valid same-spine annotation with only an unknown selector led to 'No notes available, import cancelled' before confirmation. The otherwise matched CssSelector annotation opened a confirmation listing one note for the same book.

- Affected Workflow and User Impact: Importing a structurally valid unknown-selector annotation silently omits it from the confirmation data, preventing this path from preserving it.

- Reproducibility: Consistently reproducible

### BUG-019: Library carousel arrows are excluded from the accessibility tree

- Environment and Preconditions: Thorium Reader 3.4.1-alpha.1 at the fixed pin on Ubuntu/Xorg. Open Home with enough imported publications to enable the next arrow in a publication carousel.

- Steps to Reproduce:

  1. Open Home and locate an enabled next arrow beside a publication carousel.
  2. Inspect its visible state and translated aria-label in the running library DOM.
  3. Capture the same page's accessibility tree and compare its buttons with the visible arrow.

- Expected Behavior: Enabled visible carousel arrows should be exposed to assistive technology with their translated previous/next names.

- Basis for Expected Behavior: An enabled, visible publication-carousel button must be exposed by its translated name in the accessibility tree. The same running page supplies the visible target, DOM state, and neighboring accessible-button control.

- Actual Behavior: On the fixed Home page, two visible next-carousel buttons were enabled and named in the DOM, but each had aria-hidden=true. The captured accessibility tree listed neighboring library buttons and publication menus, yet omitted both next-carousel buttons.

- Affected Workflow and User Impact: A screen-reader user navigating the Home page's buttons cannot discover the enabled carousel arrows, limiting access to publications outside the visible row.

- Reproducibility: Consistently reproducible

### BUG-020: Publication without an author has a dangling separator in its card tooltip

- Environment and Preconditions: Thorium Reader 3.4.1-alpha.1 at the fixed pin on Ubuntu/Xorg. Import the authorless Community Garden EPUB and the controlled Author Title Control EPUB with dc:creator Ada Example.

- Steps to Reproduce:

  1. Open Home or All publications and hover the authorless Community Garden card.
  2. Read its tooltip and title attribute, then compare with the author-bearing control card.

- Expected Behavior: A card without author metadata should use only the publication title as its tooltip; the title-author separator should appear only when an author follows it.

- Basis for Expected Behavior: The matched author-bearing card renders 'Author Title Control - Ada Example'. A separator with no following author adds punctuation with no semantic content.

- Actual Behavior: The authorless Community Garden card exposes 'Community Garden - ' as both tooltip and title attribute; the controlled author-bearing card exposes 'Author Title Control - Ada Example'.

- Affected Workflow and User Impact: The library announces and displays a dangling separator for books lacking author metadata, making card names less clear to sighted and assistive-technology users.

- Reproducibility: Consistently reproducible

### BUG-021: Settings tab groups lack accessible names in library and reader dialogs

- Environment and Preconditions: Thorium Reader 3.4.1-alpha.1 at the fixed pin on Ubuntu/Xorg. Open Library Settings and Reader Preferences for an imported EPUB.

- Steps to Reproduce:

  1. Open Library Settings and inspect its visible vertical tab group and accessibility tree.
  2. Open Reader Preferences for the Book EPUB and inspect the corresponding tab group and accessibility tree.
  3. Compare each group's accessible name with its named dialog and individually named tabs.

- Expected Behavior: The Settings tab group in each dialog should have an accessible name that identifies its purpose, for example through the visible Preferences heading.

- Basis for Expected Behavior: The WAI-ARIA tabs pattern allows a tablist to be named with aria-label or aria-labelledby. Both dialogs display a Preferences heading and expose named child tabs, providing a concrete label for each otherwise anonymous group.

- Actual Behavior: The fixed program's library and reader tablists each appeared in the accessibility tree with an empty accessible name; their enclosing dialogs and child tabs had names. Neither rendered tablist had aria-label or aria-labelledby.

- Affected Workflow and User Impact: Screen-reader tab-group navigation announces an unnamed tablist, removing the visible Preferences context from the group itself.

- Reproducibility: Consistently reproducible

### BUG-022: Opening a second publication menu leaves the first menu open

- Environment and Preconditions: Thorium Reader 3.4.1-alpha.1 at the fixed pin on Ubuntu/Xorg. The All publications grid contains adjacent Author Title Control and Subscript Speech Fixture cards.

- Steps to Reproduce:

  1. Open All publications and activate the Author Title Control card's menu.
  2. Confirm only its menu is visible, then activate the adjacent Subscript Speech Fixture card's menu.
  3. Inspect the expanded states and visible menu panels for both cards.

- Expected Behavior: Opening a second publication context menu should close the first, leaving one active menu and an unambiguous action target.

- Basis for Expected Behavior: These menus each contain destructive and export actions for a specific publication. A single active context menu is needed so the visible actions clearly belong to the newly selected card.

- Actual Behavior: The first menu alone produced one expanded trigger and one visible dialog. After opening the adjacent card's menu, both triggers remained aria-expanded=true and both action dialogs were simultaneously visible side by side.

- Affected Workflow and User Impact: Two publication action menus remain open at once, increasing the chance of applying Delete, Save as, or note actions to the wrong book.

- Reproducibility: Consistently reproducible

### BUG-023: English publication metadata has no language tag in French Reader information

- Environment and Preconditions: Thorium Reader 3.4.1-alpha.1 at the fixed pin on Ubuntu/Xorg with the interface set to French. Import Author Title Control, whose OPF declares dc:language=en, and open its Reader information dialog.

- Steps to Reproduce:

  1. Open Author Title Control and select Informations in the Reader toolbar.
  2. Confirm the French dialog labels, the English (en) publication language field, and the English title and author.
  3. Inspect the actual title and author elements and their ancestor language attributes in the running dialog.

- Expected Behavior: Publication title and author metadata in the French interface should carry an English language tag, so assistive technology can select the publication language for those names.

- Basis for Expected Behavior: The imported EPUB explicitly declares dc:language=en, and the same information dialog displays English (en). The English metadata is embedded in otherwise French application chrome.

- Actual Behavior: The French information dialog displayed Author Title Control and Ada Example and showed Langue: English (en), but the metadata title and author nodes and their ancestor chain carried no lang attribute; the Reader document root also had an empty lang.

- Affected Workflow and User Impact: The information panel provides no language signal for the English book title and author when read within French UI.

- Reproducibility: Consistently reproducible

### BUG-024: Dismissed notification wrapper intercepts pointer clicks on Library Settings

- Environment and Preconditions: Thorium Reader 3.4.1-alpha.1 at the fixed pin on Ubuntu/Xorg. The French All publications page has produced import-error notifications near the bottom-left Settings button.

- Steps to Reproduce:

  1. Trigger an import-error toast, then dismiss the visible notification.
  2. After its card slides away, inspect the pointer target over the Settings button and click its visible position.
  3. Check Settings expansion, then directly activate the same Settings button as a control.

- Expected Behavior: When notifications are dismissed, their overlay should stop intercepting pointer input so Settings can be opened by clicking its visible button.

- Basis for Expected Behavior: The Settings button remains visible and actionable. A dismissed toast has no visible action at its former position and should not retain a hit target over unrelated controls.

- Actual Behavior: After dismissal, the off-screen toast card left a 274 x 78 px wrapper over the bottom-left Settings area. elementFromPoint at the Settings button returned toasts_wrapper; a pointer click there left Settings closed. Direct activation of the same button opened Settings, isolating the hit-test obstruction.

- Affected Workflow and User Impact: A user cannot open Library Settings with the pointer while the stale notification wrapper covers the control; the observation is limited to this fixed UI state.

- Reproducibility: Consistently reproducible

### BUG-025: Reader progress remains at 2 percent after navigating to the final page

- Environment and Preconditions: Thorium Reader 3.4.1-alpha.1 at the fixed pin on Ubuntu/Xorg. Open the controlled Author Title Control EPUB, whose single long chapter contains sections 1 through 80 in paginated mode.

- Steps to Reproduce:

  1. At the chapter start, note the Reader footer progression and Information dialog value.
  2. Use the Reader's visible next-page arrow to move through the single chapter to its final displayed sections 77 through 80.
  3. Confirm the embedded publication viewport is at its maximum horizontal scroll, then reopen Information and compare the progression value.

- Expected Behavior: The Reader's progression indicator and Information dialog should advance as the user moves from the first to the final page of a long single-chapter EPUB.

- Basis for Expected Behavior: The same embedded publication viewport moved from the beginning to its maximum horizontal scroll, showing the last numbered section; a progress indicator for that publication should reflect the new location.

- Actual Behavior: The Reader showed sections 77 through 80 at scrollLeft 4800 of maximum 4800 after next-page actions, yet the footer span still had width 1.9574% and the Information dialog still reported 1/1 (Long Page) [2%], unchanged from the chapter start.

- Affected Workflow and User Impact: A reader near the end sees a misleading near-start progression value for this publication.

- Reproducibility: Consistently reproducible

### BUG-026: OPDS catalog form saves non-URL text and fails only when the catalog is opened

- Environment and Preconditions: Thorium Reader 3.4.1-alpha.1 at the fixed pin on Ubuntu/Xorg. Open My catalogs and its Add OPDS catalog dialog.

- Steps to Reproduce:

  1. Enter a catalog name and the address 'not a url'.
  2. Observe that the Add button is enabled and the form reports valid, then submit it.
  3. Open the saved catalog card and compare with the form state for the well-formed http://127.0.0.1:8765/opds address.

- Expected Behavior: Reject a malformed address in the Add catalog form before saving a catalog that cannot be opened.

- Basis for Expected Behavior: The field is labeled Address for an OPDS catalog. The running application's own catalog page subsequently rejects the saved value as 'Not a valid URL'; the well-formed loopback address is the paired syntax control.

- Actual Behavior: The form accepted 'not a url', created an Invalid URL catalog card whose title included that address, and opening it displayed 'Not a valid URL Invalid URL' instead of a catalog.

- Affected Workflow and User Impact: A user can save an unusable OPDS catalog without any form-level validation and encounters the error only on opening it.

- Reproducibility: Consistently reproducible

### BUG-027: Reader Preferences dock controls retain English names in the French interface

- Environment and Preconditions: Thorium Reader 3.4.1-alpha.1 at the fixed pin on Ubuntu/Xorg with French selected. Open an EPUB and Reader Preferences.

- Steps to Reproduce:

  1. Open the Reader Preferences dialog and confirm its French heading, tabs, and Fermer button.
  2. Inspect the enabled left and right dock buttons' accessible names in the same dialog.

- Expected Behavior: The dock controls' accessible names should use the selected French interface language, as the adjacent dialog controls do.

- Basis for Expected Behavior: The same running dialog exposes French 'Préférences du lecteur' and 'Fermer' labels, so its dock actions are application-supplied controls in that language context.

- Actual Behavior: The enabled dock buttons had the English aria-labels 'Dock panel to the left' and 'Dock panel to the right'; the adjacent Close button had the French aria-label 'Fermer'.

- Affected Workflow and User Impact: A French screen-reader user encounters English names for the Reader Preferences dock actions.

- Reproducibility: Consistently reproducible

### BUG-028: Reader Preferences tabs contain heading elements inside tab buttons

- Environment and Preconditions: Thorium Reader 3.4.1-alpha.1 at the fixed pin on Ubuntu/Xorg. Open an EPUB and Reader Preferences in modal view.

- Steps to Reproduce:

  1. Open Reader Preferences and inspect the rendered tab buttons in the actual dialog.
  2. Compare their child elements with the dialog's separate heading and its content headings.

- Expected Behavior: Tab buttons should contain phrasing content for their labels; section heading elements should remain outside button content.

- Basis for Expected Behavior: The HTML button content model permits phrasing content, whereas h3 is a heading element. The dialog already has a separate h2 title and content h4 headings, so tab labels need no h3 descendants.

- Actual Behavior: Each of the four Reader Preferences role=tab buttons contained an h3 child. The rendered dialog heading list consequently included four tab-label h3 elements between the h2 dialog/content headings and h4 setting headings.

- Affected Workflow and User Impact: The dialog emits invalid button content and adds tab labels to the document heading outline, confusing heading-based inspection and navigation.

- Reproducibility: Consistently reproducible

### BUG-029: Read Aloud omits subscript and superscript words from speech

- Environment and Preconditions: Thorium Reader 3.4.1-alpha.1 at the fixed pin on Ubuntu/Xorg with working English espeak-ng TTS voices. Import subsup-readaloud.epub, which shows 'Target: alpha beta gamma and delta epsilon zeta.' with beta in sub and epsilon in sup; import the matched plain-control EPUB with both words untagged.

- Steps to Reproduce:

  1. Open the target publication and confirm the full target sentence is visible in its publication webview.
  2. Activate Thorium Read Aloud and inspect the speech-dispatcher speak message queued to espeak-ng.
  3. Open the matched plain-control publication, activate Read Aloud, and compare its queued speak message.

- Expected Behavior: Read Aloud should include beta and epsilon in the target sentence, just as it does in the same untagged sentence.

- Basis for Expected Behavior: Subscript and superscript are visible publication text, and the matched plain-control TTS path speaks the same words. Omitting them changes the content of the sentence.

- Actual Behavior: The real target Read Aloud run queued 'Target: alpha  gamma and delta  zeta.' at 12:28:18 UTC, omitting beta and epsilon. The plain control queued 'Target: alpha beta gamma and delta epsilon zeta.' at 12:30:40 UTC. Both speech-dispatcher messages were accepted by espeak-ng and had begin/end events; both webviews showed the complete sentence before activation.

- Affected Workflow and User Impact: Readers using Read Aloud miss subscript and superscript words in the tested XHTML pattern. The result is limited to the queued TTS text on this fixed build.

- Reproducibility: Consistently reproducible

### BUG-030: Arabic search without vowel marks misses the marked occurrence of the same base word

- Environment and Preconditions:
  Thorium Reader 3.4.1-alpha.1 at commit 346f83fb8a3ff62f7f3bb26feeec496ac62fec8e on Ubuntu/Xorg. Open arabic-search.epub; the body contains both كِتَاب and كتاب. The exact EPUB is deployed at /opt/swe-gui/fixtures/thorium/arabic-search.epub.

- Steps to Reproduce:

  1. Copy /opt/swe-gui/fixtures/thorium/arabic-search.epub to a user-writable directory and import/open that working copy. Its marked and unmarked words are the target and normal-query controls in the same document.
  2. Submit the unmarked reader search query كتاب and record the result count.
  3. Submit the differently marked query كَتاب and record the result.
  4. Submit the exact marked text كِتَاب as a matching control.

- Expected Behavior:
  Searching for كتاب without optional vowel marks should locate both the unmarked and marked occurrences in this fixture.

- Basis for Expected Behavior:
  The publication contains the same base-letter sequence with and without optional vowel marks. Locating the marked passage from the ordinary unmarked spelling is a language-aware text-discovery expectation. This does not assert that all vowel changes or all differently marked Arabic words have identical meanings.

- Actual Behavior:
  The unmarked query returned one match rather than both visible occurrences. كَتاب returned no match. Exact marked query كِتَاب returned one match and highlighted the marked word.

- Affected Workflow and User Impact:
  A reader using the unmarked spelling misses the marked passage, even though the exact marked query locates it.

- Reproducibility:
  Consistently reproducible
