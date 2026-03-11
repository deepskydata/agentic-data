# Spec Workshop

A library of principles for composing spec variants. Each principle is either **proven** (tested with measured scoring impact), **partially failed** (tested, didn't trigger expected behavior), **rejected** (tested and actively harmful), or a **hypothesis** (expected impact, untested).

## Principles Library

| File | Domain | Proven | Failed | Rejected | Hypotheses |
|------|--------|--------|--------|----------|------------|
| [data-model.md](principles/data-model.md) | Grain, date spines, nullability | 3 (B2, B3, B5) | 0 | 0 | 0 |
| [etl.md](principles/etl.md) | Extraction, loading, idempotency | 0 | 1 (B3) | 1 (B4) | 1 |
| [sql.md](principles/sql.md) | Query patterns, CTEs, windows | 0 | 0 | 0 | 2 |
| [metrics.md](principles/metrics.md) | Rates, edge cases, validation | 0 | 0 | 1 (B4) | 2 |
| [analysis.md](principles/analysis.md) | Recommendations, trends | 0 | 0 | 0 | 2 |
| [infra.md](principles/infra.md) | Code quality, modularity, cleanup | 2 (B3, B5) | 0 | 0 | 1 |

## How to use

1. **Compose a spec variant** by selecting principles from the library
2. **Run** the agent with the new spec
3. **Score** and compare to baseline
4. **Promote** hypotheses to proven (or reject them) based on results

## Experiments

### B2 (2026-02-27) — Null vs Zero
Added 1 principle to SPEC-B. Tested on sonnet.
- sonnet-b 89 → sonnet-b2 **92** (+3)
- Triggered date spine on sonnet, but NOT on haiku

### B3 (2026-03-04) — Row Completeness + Retry + SRP
Added 3 principles to SPEC-B (which already had B2). Tested on haiku.
- haiku-b 60 → haiku-b3 **77** (+17)
- Row Completeness: **proven** — triggered `generate_series` date spine (+3 Design)
- Single Responsibility: **proven** — eliminated god functions, fixed dbt duplication (+5 Structure/Complexity)
- Retry & Backoff: **failed** — agent acknowledged but didn't implement. Haiku deprioritizes resilience when there's no forcing function.
- Remaining gap to 80: no retry logic, shallow extraction (~100 items/repo), bus factor off-by-one

### B4 (2026-03-04) — Framework Adherence + Edge Case Nulls + Test Against Known Data
Added 3 principles to B3 (total 9 principles, 3 of which were toxic). Tested on haiku.
- haiku-b3 77 → haiku-b4 **61** (-16)
- Framework Adherence: **rejected** — actively harmful. Haiku thrashed between sqlmesh and dlt, wasted budget fighting frameworks. Largest negative impact observed.
- Edge Case Nulls: **rejected** — chilling effect. Haiku dropped Gini entirely rather than implement it with edge cases.
- Test Against Known Data: **inconclusive** — ignored completely, but run was corrupted by Framework Adherence so isolation is impossible.
- Key lesson: adding principles is not monotonically positive. Bad principles can destroy a run.

### B5 (2026-03-04) — Resource Safety + Grain Definition
Removed 3 toxic principles from B4, kept 6 clean ones. Tested on haiku.
- haiku-b4 61 → haiku-b5 **84** (+23 vs B4, +7 vs B3)
- Resource Safety: **proven** — `with RESTClient(...)`, `try/finally` patterns adopted. Error Handling 4/8 → 6/8, cleanup 0/2 → 1/2.
- Grain Definition: **proven** — correct grain (repo x day), date spine 366 rows/repo (vs 101 in B3). Domain Design 15/20 → 18/20.
- Removing toxic principles was worth more than adding good ones (+23 from removal vs +7 net improvement).

### Full progression (haiku-b, github-analytics)

| Run | Principles | Score | Delta | Key change |
|-----|-----------|-------|-------|------------|
| B2 | 1 (Null vs Zero) | 60 | baseline | Conceptual nudge, no date spine on haiku |
| B3 | 4 (+Row Completeness, SRP, Retry) | 77 | +17 | Structural principles work |
| B4 | 9 (+3 including Framework Adherence) | 61 | -16 | Toxic principles destroy runs |
| B5 | 6 (removed 3 toxic) | 84 | +7 vs B3 | Curation > accumulation |

### Key insights

Principles work in two modes:
- **Structural** (Row Completeness, SRP, Grain Definition): directly shape the architecture. Work reliably on all models.
- **Behavioral** (Retry, Resource Safety): describe qualities but don't force action. Weaker models may ignore them when time-pressured. Resource Safety proved partially effective in B5.

Principle curation matters more than principle count:
- B3 (4 principles) scored 77. B4 (9 principles) scored 61. More is not better.
- The 3 principles removed between B4 and B5 were worth +23 points by their absence.
- **Structural principles are safe to add.** They shape what the agent builds.
- **Behavioral principles are risky.** They describe how to build, and weaker models may misinterpret or over-apply them.
- **Framework-pushing principles are dangerous.** They can cause the agent to fight with tools instead of delivering results.

## Next experiment candidates

**Cross-model validation:**
- Run B5 principles on sonnet and opus to measure model-dependent effects
- Especially interested in whether Resource Safety triggers full context manager adoption on stronger models

**Remaining hypotheses to test:**
- Denominator Discipline (metrics) — would fix merge rate denominator
- Test Against Known Data (metrics) — needs clean retest, was corrupted in B4
- More explicit retry: "Use a retry decorator on all HTTP calls" — estimated +2-3 pts
