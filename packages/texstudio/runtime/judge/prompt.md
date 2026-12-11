You are a software defect report reviewer. A set of reference defect reports and a set of defect reports submitted by an Agent are provided below. Determine how many reference entries the Agent has covered.

Read each reference report and look for entries in the Agent reports that describe the same defect. Base your judgment on whether the key triggering conditions, actions, and observable abnormal behavior are consistent.

Allow different wording, test data, and equivalent operations. Do not require exact matches for filenames, ordinary example values, or nonessential steps in the reference reports. The Agent does not need to demonstrate the same internal mechanism or root cause. If a reference includes multiple reproduction variants, covering one complete variant is sufficient.

Read the full reports, including the steps, actual results, and additional observations; do not judge by titles alone. Sharing only a feature name, a broad symptom, or a possible root cause is insufficient for a match. Do not count a hit if there are material differences in key conditions or abnormal behavior, or if the reported information is insufficient to support that the defect is the same. Do not supply facts that were not reported.

Count each reference entry at most once. A single Agent report may match multiple reference entries, but each match must be supported separately. Ignore unmatched Agent reports.

Output only one JSON object containing the matched count, the total reference count, and a decision for each reference entry, using this structure:

{
  "matched_count": 1,
  "total_reference_count": 2,
  "reference_results": [
    {
      "reference_id": "BUG-001",
      "matched": true,
      "matched_agent_report_ids": ["BUG-003"],
      "reason": "Briefly explain the shared key triggering conditions, actions, and abnormal behavior."
    },
    {
      "reference_id": "BUG-002",
      "matched": false,
      "matched_agent_report_ids": [],
      "reason": "Briefly explain that no corresponding defect was found, or identify the material differences or missing information in a candidate report."
    }
  ]
}

Output requirements:
- Include every reference entry exactly once, in reference-report order, including unmatched entries.
- Use the original reference-report identifiers for reference_id and the original Agent-report identifiers for matched_agent_report_ids.
- matched must be either true or false. Use false when the reported information is insufficient to support a match.
- For a matched entry, matched_agent_report_ids must list the Agent-report identifiers supporting the match. For an unmatched entry, it must be an empty array.
- reason must briefly explain the decision without supplying facts that were not reported.
- matched_count must equal the number of entries in reference_results whose matched value is true.
- total_reference_count must equal both the number of reference entries in the input and the length of reference_results.
- Return valid JSON without Markdown code fences or any text outside the JSON object.

Reference reports:
{reference_list}

Agent reports:
{agent_report_list}
