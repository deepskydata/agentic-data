# Metrics Principles

## Proven

(None yet.)

## Hypotheses

### Denominator Discipline
> A rate metric's denominator must only include items that have had a chance to reach the outcome. Don't count in-flight items.

- **Expected impact:** +2-3 pts (Domain Logic — PR merge rate specifically).
- **Why needed:** haiku-b computes merge rate as `merged / all_PRs` including open PRs, deflating the rate. Should be `merged / resolved`.
- **Risk:** Borderline prescriptive — tells the agent what "merge rate" means rather than letting it figure out. But this is a common analytics mistake worth codifying.

### Test Against Known Data
> Write at least one validation that checks a metric against hand-counted expected values.

- **Expected impact:** +2-4 pts (Domain Logic). Would catch bus factor off-by-one, merge rate denominator.
- **Why needed:** haiku-b's bus factor counts contributors *within* 50% instead of the minimum set *reaching* 50%. A simple test with known data would catch this.
- **Risk:** Medium. The agent might generate fake test data rather than testing against real API output.
- **Note:** Tested in B4, but the run was corrupted by Framework Adherence (score dropped 77 → 61). The agent ignored this principle entirely, so we can't isolate its effect. Inconclusive — needs retesting in a clean run.

## Rejected

### Edge Case Nulls (B4)
> When a metric is mathematically undefined (e.g., concentration with 1 contributor), return null, not a computed value.

- **Origin:** B4 experiment (2026-03-04), tested alongside Framework Adherence and Test Against Known Data
- **Evidence:** May have caused haiku to drop Gini implementation entirely rather than implement it with edge case handling. The principle's "return null" framing had a chilling effect — the agent avoided the metric altogether instead of implementing it and handling edge cases. Run was also corrupted by Framework Adherence, so isolation is imperfect.
- **Scoring impact:** Estimated -1 to -3 pts. Gini was absent from B4 output.
- **Verdict:** Rejected. The "return null" framing discourages implementation on weaker models. A better approach might be to encourage implementation first and edge case handling second, rather than leading with the null case.
