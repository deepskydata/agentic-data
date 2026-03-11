# Data Model Principles

## Proven

### Null vs Zero (B2)
> Null means unknown. Zero means nothing happened. Your output must never confuse the two.

- **Origin:** B2 experiment (2026-02-27)
- **Evidence:** sonnet-b 89 → sonnet-b2 92. Triggered date spine, COALESCE to 0, explicit validation.
- **Scoring impact:** +3 on sonnet. Did NOT trigger date spine on haiku (2026-03-04, score 60).
- **Verdict:** Works on capable models, insufficient alone for weaker ones.

### Row Completeness (B3)
> Every day in the date range must have a row for every entity, even if nothing happened.

- **Origin:** B3 experiment (2026-03-04), tested alongside Retry & Backoff and Single Responsibility
- **Evidence:** haiku-b 60 → 77 (+17 combined). Date spine appeared with `generate_series` + `coalesce(..., 0)`. Domain Design rose from 12/20 → 15/20.
- **Scoring impact:** +3 pts Domain Design (estimated contribution from this principle alone).
- **Verdict:** Proven effective on haiku. The explicit structural nudge ("must have a row") succeeds where the conceptual nudge ("zero means nothing happened") didn't.
- **Note:** Works best paired with Null vs Zero (B2). Together they ensure both the structural spine and the semantic handling.

### Grain Definition (B5)
> Define the grain of each output table before writing any transformation logic. Document it.

- **Origin:** B5 experiment (2026-03-04), tested alongside Resource Safety
- **Evidence:** haiku-b grain was correct (repo x day), date spine had 366 rows/repo (vs 101 in B3). Domain Design rose from 15/20 (B3) to 18/20 (B5). The principle forced explicit thinking about what one row represents, which directly improved the date spine and table structure.
- **Scoring impact:** +3 pts (Domain Design). Clean structural improvement.
- **Verdict:** Proven effective on haiku. This is a structural principle — it shapes architecture directly rather than describing a quality. Consistent with the pattern that structural principles work reliably on all models.

## Hypotheses

(None remaining — all have been tested.)
