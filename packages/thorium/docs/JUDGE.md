# Evaluation

The evaluator compares a submitted report with the reference entries using `runtime/judge/prompt.md`. Matching depends on the triggering conditions, actions and observable abnormal behavior. Equivalent wording, inputs and operations are allowed. Each reference entry counts at most once. Unmatched submitted findings do not increase the reference coverage score.

The Judge returns a JSON object with `matched_count`, `total_reference_count` and `reference_results`. Each reference result records its reference ID, a match decision, supporting Agent report IDs and a brief reason, in reference-report order. The scorer checks the counts and reference entries, then saves the decisions in `score.json` alongside the aggregate `hits`, `total`, `score` and `coverage` fields. `reward.json` contains the coverage ratio. Raw Judge output is retained in `judge_raw.txt`.

The scorer also accepts a single-line `K / G` answer; that format contains no per-reference decisions. K is the number of matched reference entries and G is the fixed reference count for this task. This is reference coverage, not task success rate or a count of all possible defects in the software.

The controller extracts text from the submitted HTML and validates the report structure. Images, external links and attachments are not Judge inputs. Reference reports stay on the controller; they must not be supplied as agent task inputs.

Failed selected tasks retain their reference denominator and receive zero in the complete-run aggregate. If a valid Judge result was recorded before a later resource or execution failure, its counts and per-reference decisions remain in `judge-score.json` and task status, while `score.json` records the zero aggregate contribution without per-reference decisions. K/G-only scores contain no per-reference decisions. Configure the Judge model, effort, endpoint and credential path independently of the agent.
