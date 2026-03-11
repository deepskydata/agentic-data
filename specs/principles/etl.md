# ETL Principles

## Proven

### Retry & Backoff (B3) — PARTIALLY FAILED
> Transient failures should not crash the pipeline. Network calls should retry with backoff.

- **Origin:** B3 experiment (2026-03-04), tested alongside Row Completeness and Single Responsibility
- **Evidence:** haiku-b ignored this principle entirely. Still uses raw `requests.get` with no retry, no backoff, no rate-limit handling. Error Handling went 2/8 → 4/8, but the improvement came from better null handling (date spine), not retry logic. Domain Practices went 4/10 → 5/10 — marginal.
- **Scoring impact:** ~0 pts directly attributable. The agent acknowledged it in the README but didn't implement it.
- **Verdict:** Haiku doesn't act on resilience principles when there's no immediate failure forcing it. The principle was understood but deprioritized. May need pairing with a more concrete nudge like "wrap network calls in a retry decorator" or testing on a stronger model.

## Hypotheses

### Idempotent Extraction
> Re-running extraction with the same inputs must produce the same database state, without manual cleanup.

- **Expected impact:** +1-2 pts (Domain Practices + Error Handling).
- **Why needed:** haiku-b's run.sh crashes on re-run because `uv venv` fails if .venv exists. DELETE-then-INSERT is fine but no transaction wrapping.
- **Risk:** Low. Basic expectation.

## Rejected

### Framework Adherence (B4)
> If you choose a framework, use it end-to-end. Don't duplicate its work in another layer.

- **Origin:** B4 experiment (2026-03-04), tested alongside Edge Case Nulls and Test Against Known Data
- **Evidence:** Actively harmful. Haiku thrashed between sqlmesh and dlt, wasting budget trying to get frameworks working. Score dropped 77 → 61 (-16). The principle pressured the agent to commit to a framework it couldn't get working, instead of falling back to simpler Python.
- **Scoring impact:** Estimated -10 to -16 pts. Largest single-principle negative impact observed.
- **Verdict:** Rejected. This is a behavioral principle that backfires on weaker models. Haiku interpreted "use it end-to-end" as pressure to adopt and fight with a framework rather than "if you already chose one, don't duplicate it." The original problem (dead dbt code) was already solved by Single Responsibility (B3).
- **Note:** May work on stronger models that can successfully adopt frameworks, but too risky to include in a general spec.
