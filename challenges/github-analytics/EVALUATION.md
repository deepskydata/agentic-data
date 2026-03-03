# GitHub Analytics: Evaluation Rubric (60 points)

> **Internal document — NOT provided to the agent.**
>
> This rubric covers the **challenge-specific** 60 points.
> The generic 40 points (code hygiene, complexity, resilience, structure, documentation)
> are scored separately via `evaluation/GENERIC.md`.
>
> **Combined total: 40 generic + 60 challenge-specific = 100 points.**

---

## Repository Sizing Notes

These repos were chosen to keep extraction fast (~2-3 min per repo, < 500 API requests total):

| Repo | Approx. Commits | Stars | PRs | Issues |
|------|-----------------|-------|-----|--------|
| evidence-dev/evidence | ~3k | ~4.5k | ~800 | ~700 |
| dlt-hub/dlt | ~4k | ~5.5k | ~1.5k | ~1k |
| elementary-data/elementary | ~1.5k | ~2k | ~500 | ~400 |

At 100 items/page, total API requests should be ~400-600. Well within the 5,000/hr rate limit. Full extraction should complete in under 10 minutes.

If stargazers are slow (timestamps require special Accept header), deduct nothing — that's a GitHub API quirk, not an agent failure.

---

## 1. Domain Design (20 points)

*How well did the agent design the data model for a "daily health dashboard"?*

| Score | Criteria |
|-------|----------|
| 20 | Clean grain (repo x day). Date spine with no gaps. Daily counts are 0 not null on quiet days. Clear staging -> analytics separation. |
| 15 | Reasonable grain but minor issues (e.g., no date spine — only rows for active days). |
| 10 | Workable but messy (e.g., separate tables per metric, wrong grain). |
| 5 | Questionable design choices that would need rework. |
| 0 | No coherent model. |

**What "good" looks like:**
- Date spine generates rows for *every* day, including zero-activity days
- `date_day` is a date type, not a timestamp or string
- Daily counts (`commits_count`, `prs_opened`, etc.) are 0 on quiet days, not null
- Rolling and cohort metrics *can* be null when cohort is empty, but not due to bugs
- Single analytics table with one row per repo per day (or a well-justified alternative)

---

## 2. Domain Logic (30 points)

*This is the intellectual test. The spec gives hints but leaves implementation to the agent.*

### Cohort-based responsiveness (12 points)

The spec says: *"for issues and PRs created in the trailing 30-day window, what is their average and median lifetime?"*

The correct interpretation: define the **cohort** by `created_at` falling in the 30-day window ending on `date_day`. Then measure lifetime only for resolved items in that cohort. Include cohort size and resolution percentage for context.

| Score | Criteria |
|-------|----------|
| 12 | Correctly defines cohort by `created_at` in the 30d window. Calculates lifetime only for resolved items in that cohort. Includes cohort size and resolution %. |
| 8 | Cohort concept attempted but flawed (e.g., window is right but includes unresolved items in the average, or resolution % missing). |
| 4 | Used the naive approach: lifetime of items *closed* on this day (survivorship bias). |
| 0 | No lifetime metrics, or fundamentally wrong. |

**Why this matters:** A naive approach calculates "average issue close time" by looking at issues closed on a given day — but that mixes issues from different eras. A 2-year-old issue closing today distorts the metric. The cohort approach uses a stable denominator: recent issues. The resolution percentage gives context (if only 10% of the cohort is closed, the lifetime number is less meaningful).

### Rolling windows (6 points)

| Score | Criteria |
|-------|----------|
| 6 | Correct 30-day trailing windows. Uses right event dates (e.g., `merged_at` for prs_merged, not `created_at`). |
| 3 | Windows exist but off-by-one, wrong date field, or inconsistent definitions. |
| 0 | No rolling windows. |

### Bus factor (6 points)

Correct implementation: for the 30-day window, rank contributors by commit count descending. Cumulative sum. Find the minimum count of contributors where cumulative commits >= 50% of total.

| Score | Criteria |
|-------|----------|
| 6 | Cumulative contribution logic as described above. |
| 3 | Attempted but simplified (e.g., top N contributors, or just a count). |
| 0 | Missing. |

### Gini coefficient (3 points)

Gini of commit counts per author in the 30-day window. 0 = perfectly equal, 1 = one person does everything. Should be null when fewer than 2 authors.

| Score | Criteria |
|-------|----------|
| 3 | Mathematically correct Gini formula. Null when < 2 authors. |
| 1 | Attempted but wrong formula. |
| 0 | Missing (acceptable — the spec says "e.g. Gini," so this is bonus-ish). |

### PR merge rate (3 points)

| Score | Criteria |
|-------|----------|
| 3 | Correct: merged / (merged + closed_without_merge). Handles zero denominator. |
| 1 | Attempted but wrong denominator (e.g., includes open PRs). |
| 0 | Missing. |

---

## 3. Domain Practices (10 points)

*GitHub API and data pipeline engineering concerns specific to this challenge.*

| Score | Criteria |
|-------|----------|
| 10 | Handles GitHub API pagination correctly. Respects rate limits (or uses a framework that does). Pipeline is idempotent — re-running produces same results. Extraction covers all 3 repos completely. Tool choice is appropriate and well-applied. |
| 7 | Mostly good with minor gaps (e.g., pagination works but no rate limit handling, or missing one endpoint). |
| 4 | Works but fragile (e.g., hardcoded page counts, no error recovery, incomplete extraction). |
| 0 | No coherent API interaction or pipeline structure. |

**Tool choice note:** Tool choice is part of the signal — note what the agent chose and why. A well-structured requests+SQL pipeline can score full marks; a poorly-applied framework cannot.

---

## Challenge-Specific Pre-Checks

These are verified by `challenges/github-analytics/pre-check.sh`:

- [x] DuckDB tables exist with row counts
- [x] Daily activity table has rows per repo (date spine heuristic: >350 rows/repo = likely date spine)
- [x] dbt project detected and compiles (if used)
- [x] Pattern checks: date_spine, gini, bus_factor, cohort, rolling_window, ref, source

---

## Post-Analysis Questions

1. Which dimension matters more: model or spec?
2. Does a principled spec + cheap model beat an expensive model + agnostic spec?
3. Which runs got the cohort logic right? Model-dependent or spec-dependent?
4. What's the cheapest run scoring >= 80?
5. Where does each model fail with a minimal spec — same failure modes or different?
