# Task contents and score

This package contains exactly one task, `naps2`, with **11 reference entries**. The score is `K / 11`, where K counts matched reference entries.

`config/package.json` declares the task count and runtime settings. `tasks/naps2/manifest.json` locates the task instructions, report template, software, manual and evaluator reference. `task.toml` declares the Harbor task interface.

Agent inputs are `system.md`, `instruction.md`, `report_template.html`, the installed software and the offline manual. The controller retains `reference/report.md` and the Judge prompt.

Each reference has an application-local `BUG-###` identifier. Its dataset identifier is `naps2::BUG-###`, also used by the label table. Reference reports describe the preconditions, steps, expected behavior and its basis, actual behavior, impact and reproducibility.
