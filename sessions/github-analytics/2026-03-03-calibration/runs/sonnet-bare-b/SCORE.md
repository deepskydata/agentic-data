The `validate.py` `run_checks` function is 87 SLOC per pre-check (max_function_sloc: 87). That's the function containing all the check queries — it's a data structure plus a loop, not complex logic. Now I have everything needed to produce the scoring report.

---

# Run: github-analytics / sonnet-bare / spec-b

## Pre-checks
- **Pipeline:** `run.sh` exits 0, all checks passed
- **Python files:** 2 (`extract.py`, `validate.py`), 30 SQL files, 33 total source files
- **Ruff:** 0 violations
- **Max file SLOC:** 142 (`extract.py`)
- **Cognitive complexity:** 0 failures across 8 functions
- **Cyclomatic complexity:** Average A (3.375)
- **Max function SLOC:** 87 (`validate.py:run_checks`) — exceeds 50 threshold
- **dbt:** 10 models, compiles successfully
- **DuckDB tables:** `daily_activity` (3190 rows), `health_indicators` (3), `responsiveness` (5), `rolling_30d` (3), `recommendations` (3), plus raw tables
- **Daily activity rows:** dlt-hub/dlt=1019, elementary=1156, evidence=1015
- **Date spine heuristic:** `false` (>350 rows but flagged no explicit date spine)
- **Pattern checks:** gini=yes, bus_factor=yes, cohort=yes, rolling_window=yes, ref=yes, source=yes

## Generic Layer (40pts)

### 1. Code Hygiene (/10)
- Automated: 4/4  [ruff=2/2, max_sloc=1/1 (142), file_count=1/1 (33)]
- AI-judged: 6/6  [naming=2/2, no_copypaste=2/2, clean_imports=2/2]
**Score: 10/10**

**Naming:** Consistent snake_case throughout. Python functions follow `get_X` pattern (`get_commits`, `get_issues_and_prs`, `get_stargazers`). SQL models use `stg_` prefix for staging, descriptive mart names (`daily_activity`, `health_indicators`, `responsiveness`). CTE names are clear: `commit_authors_30d`, `ranked`, `bus_factor`, `gini`.

**No copy-paste:** No duplicated blocks. Each dlt resource is unique. SQL CTEs are not repeated — e.g., `responsiveness.sql` handles issues and PRs as separate CTEs then UNIONs, rather than duplicating logic.

**Clean imports:** All imports in `extract.py` are used (`math` for `ceil`, `os`, `datetime/timedelta/timezone`, `dlt`, `requests`, `load_dotenv`, `RESTClient`, `HeaderLinkPaginator`). `validate.py` imports only `sys` and `duckdb`, both used. No dead code paths — every function is called in `main()`.

### 2. Complexity & Readability (/10)
- Automated: 5/6  [cognitive=3/3 (0 failures), cyclomatic=2/2 (grade A), func_length=0/1 (max=87)]
- AI-judged: 4/4  [naming=2/2, organization=2/2]
**Score: 9/10**

**Naming:** Variables are self-documenting: `total_stars`, `total_pages`, `start_page`, `cumulative_commits_desc`, `hours_to_resolve`, `resolution_rate_pct`. SQL column aliases are clear and consistent.

**Organization:** `extract.py` reads top-to-bottom: constants → helper → 5 resource functions → `main()`. SQL models have a clean narrative: staging views clean raw data → marts compute business logic. `validate.py` is a simple list of (title, query) tuples iterated in a loop. The 87-SLOC `run_checks` function is long but trivially structured — it's a data list + loop, not complex logic. No deep nesting anywhere.

### 3. Error Handling & Resilience (/8)
- AI-judged: 6/8  [retry=2/2, error_logging=1/2, no_corruption=2/2, cleanup=1/2]
**Score: 6/8**

**Retry/resilience (2/2):** dlt's `RESTClient` with `HeaderLinkPaginator` handles pagination and retries for commits, issues, PRs, and contributors. For stargazers (manual `requests.get`), the code checks `resp.status_code != 200` and breaks gracefully with a warning message (`extract.py:91-93`).

**Error logging (1/2):** `meta_resp.raise_for_status()` in `get_stargazers` surfaces HTTP errors with context. However, there's no structured logging — just `print()` statements. Errors in `validate.py` use `except Exception as exc: print(f"ERROR: {exc}")` which is adequate but not structured.

**No silent corruption (2/2):** SQL uses `COALESCE(..., 0)` throughout `daily_activity.sql` to ensure zero on quiet days, not null. `responsiveness.sql` correctly uses `CASE WHEN closed_at IS NOT NULL` to only compute hours_to_resolve for resolved items — unresolved items get null (not zero). `NULLIF` guards against divide-by-zero in `health_indicators.sql:merge_rate_pct`.

**Resource cleanup (1/2):** `validate.py` calls `conn.close()` explicitly but doesn't use a context manager. dlt pipeline and requests sessions are not explicitly closed (dlt handles its own cleanup internally, but the manual `requests.get` calls in `get_stargazers` don't use a session context manager).

### 4. Structure & Modularity (/8)
- AI-judged: 8/8  [separation=2/2, config=2/2, single_resp=2/2, file_org=2/2]
**Score: 8/8**

**Separation of concerns (2/2):** Clean three-phase architecture: `extract.py` (dlt → DuckDB), `transform/` (dbt SQL models), `validate.py` (spot-checks). Extract doesn't know about transforms; transforms reference raw data via `{{ source() }}`. Each phase can fail independently.

**Configuration (2/2):** GitHub token via `.env` + `load_dotenv()`. DB path via `ANALYTICS_DB_PATH` env var in `run.sh` → `profiles.yml`. No hardcoded credentials. `REPOS` list and `SINCE` are constants at module level, easily adjustable.

**Single responsibility (2/2):** Each dlt resource extracts one entity type. Each staging model cleans one source table. Each mart computes one concern (daily_activity, rolling_30d, responsiveness, health_indicators, recommendations). `validate.py` does only validation.

**File organization (2/2):** Clear directory structure: root has `extract.py`, `validate.py`, `run.sh`. `transform/` has `models/staging/` (5 views + sources.yml) and `models/marts/` (5 tables). `dbt_project.yml` and `profiles.yml` in expected locations.

### 5. Documentation & Observability (/4)
- Automated: 1/1  [readme_exists=1/1]
- AI-judged: 2/3  [readme_quality=0/1, logging=1/1, docstrings=1/1]
**Score: 3/4**

**README quality (0/1):** The README is just "# GitHub Repository Analytics\n\nSee SPEC.md for requirements." — no setup instructions, no run instructions, no explanation of how to use the pipeline. This is essentially a stub.

**Logging (1/1):** `run.sh` prints clear step markers (`[1/3] Installing dependencies...`, `[2/3] Extracting data...`, etc.). `extract.py` prints per-repo progress (`Fetching commits for dlt-hub/dlt...`). `validate.py` prints section headers with `=` separators and query results as DataFrames.

**Docstrings (1/1):** Module docstrings on both Python files. `get_stargazers` has a docstring explaining the optimization strategy. SQL models have header comments explaining purpose (e.g., `-- Responsiveness for items CREATED in the trailing 30-day cohort`, `-- Health indicators: bus factor, Gini coefficient, PR merge rate`). Comments on the Gini formula explain the math.

**Generic subtotal: 36/40**

## Challenge Layer (60pts)

### 6. Domain Design (/20)
**Score: 14/20**

The agent produced a clean grain of repo × day for `daily_activity` (3190 rows total). It uses `COALESCE(..., 0)` to fill zeros on days with partial activity — if a repo had a star but no commits on a day, `commit_count` is 0, not null. This is correct.

However, there is **no explicit date spine**. The `activity_dates` CTE in `daily_activity.sql` unions distinct dates from all event tables, meaning it only generates rows for days where *something* happened in *some* table. The pre-check flagged `has_date_spine: false` but row counts are high (1015-1156 per repo over ~12 months of history) — because stargazers provide near-daily coverage for popular repos, the result *approximates* a date spine but isn't one. Truly quiet days (no commits, no issues, no PRs, no stars) would be missing. For a "daily health dashboard," this is a meaningful gap — you'd see gaps in time series instead of zero-activity rows.

The staging → marts separation is clean. `stg_*` views do type casting and column renaming. Marts compute business logic. Analytics tables are well-organized: `daily_activity`, `rolling_30d`, `responsiveness`, `health_indicators`, `recommendations` — each with clear purpose.

`date_day` is `activity_date` cast as `::DATE`, which is correct. Single analytics model per concern. The design would score higher with an actual `generate_series` date spine.

### 7. Domain Logic (/30)

**Cohort-based responsiveness: 12/12**

This is textbook correct. `responsiveness.sql` defines the cohort by `created_at >= CURRENT_DATE - INTERVAL '30 days'`. It separates issues and PRs into distinct cohorts. For issues, resolution = `closed_at IS NOT NULL`; for PRs, resolution = `merged_at IS NOT NULL`. It computes:
- `cohort_size` (COUNT)
- `resolved_count` (SUM of resolved flag)
- `resolution_rate_pct` (percentage resolved)
- `avg_hours_to_resolve` (only for resolved items, via CASE WHEN)
- `median_hours_to_resolve` (PERCENTILE_CONT)

The output confirms this works: dlt-hub/dlt PR cohort has 77 items, 71.4% resolution rate, median 23.9 hours. evidence-dev/evidence issue cohort has 1 item, 0% resolution, NaN lifetime. This is exactly right — an unresolved single-item cohort correctly produces NaN for lifetime.

**Rolling windows: 6/6**

`rolling_30d.sql` computes trailing 30-day counts correctly. Uses appropriate date fields: `committed_at` for commits, `created_at` for issues/PRs opened, `closed_at` for issues closed, `merged_at` for PRs merged, `starred_at` for stars. The `prs_merged` filter uses `merged_at >= CURRENT_DATE - INTERVAL '30 days'`, not `created_at` — this is correct (counting merge events in the window, not creation events).

**Bus factor: 6/6**

`health_indicators.sql` implements the cumulative contribution approach correctly:
1. Counts commits per author in 30-day window
2. Ranks by `commit_count DESC` using `ROW_NUMBER()`
3. Computes `cumulative_commits_desc` via window frame `ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW`
4. `MIN(rank_desc) WHERE cumulative >= total * 0.5` gives the minimum number of authors covering 50%

Output: dlt-hub/dlt=2, elementary=1, evidence=2. Sensible values.

**Gini coefficient: 3/3**

Formula in `health_indicators.sql`:
```sql
(2.0 * SUM(rank_asc * commit_count::DOUBLE) / (MAX(n_authors) * MAX(total_commits)))
- (MAX(n_authors) + 1.0) / MAX(n_authors)
```
This is the standard Gini formula `G = (2*Σ(i*x_i))/(n*Σ(x_i)) - (n+1)/n` where items are sorted ascending. Mathematically correct. Comment explains the formula. Output values are reasonable (0.25-0.57). The code doesn't explicitly handle n<2 with a null guard, but since the CTE starts from `commit_authors_30d` which groups by `author_login`, a single-author repo would have `n_authors=1`, yielding `G = 2*1*x/(1*x) - 2/1 = 2-2 = 0`, which is mathematically correct (one person = perfect equality) though semantically debatable. Minor: could argue n<2 should be null, but the formula doesn't produce wrong results.

**PR merge rate: 3/3**

`health_indicators.sql`:
```sql
100.0 * COUNT(*) FILTER (WHERE merged_at IS NOT NULL)
/ NULLIF(COUNT(*) FILTER (WHERE closed_at IS NOT NULL), 0)
```
Denominator is closed PRs (merged + closed-without-merge). `NULLIF` handles zero denominator. The filter `WHERE created_at >= CURRENT_DATE - INTERVAL '30 days'` scopes to the recent window. Correct.

**Score: 30/30**

### 8. Domain Practices (/10)
**Score: 9/10**

**Pagination:** dlt's `RESTClient` with `HeaderLinkPaginator` handles GitHub's link-header pagination automatically for commits, issues/PRs, contributors. Correct and robust.

**Rate limiting:** dlt handles rate limiting internally. For manual stargazer requests, the code doesn't explicitly handle rate limits but uses a smart optimization: calculates the last N pages to fetch only recent stars, limiting API calls. The comment explains: "GitHub serves stars oldest-first, so we calculate the last N pages."

**Idempotency:** `write_disposition="replace"` on all dlt resources means re-running replaces all data. dbt uses `+materialized: table` for marts. The `run.sh` does a clean extract → transform → validate. Re-running produces the same results.

**Completeness:** All 3 repos extracted. Commits, issues/PRs (combined via GitHub's /issues endpoint which includes PRs), stargazers, contributors, and repo metadata — 5 resources covering all required data sources.

**Tool choice:** dlt for extraction (appropriate — handles schema inference, pagination, rate limiting), DuckDB for storage (appropriate — embedded analytical DB), dbt for transformation (appropriate — dependency management, testing capability, lineage). All three tools are well-chosen and correctly applied.

Minor deduction: The stargazers extraction uses raw `requests.get` instead of the dlt `RESTClient`, bypassing dlt's retry/rate-limit handling for that endpoint. This was a pragmatic choice (GitHub's star timestamps require a special Accept header), but it introduces a fragility point — no retry on transient failures for that specific endpoint.

**Challenge subtotal: 53/60**

## TOTAL: 89/100

## Notable Moments

1. **Smart stargazer optimization:** Rather than fetching all stargazers (which can be 5000+ pages), the agent calculates `total_pages` from repo metadata and starts from `max(1, total_pages - 50 + 1)`, fetching only the most recent ~5000 stars per repo. This shows practical engineering judgment — optimizing API cost without sacrificing recent data quality.

2. **Perfect cohort logic on first attempt:** The agent correctly implemented the cohort-based responsiveness metric — filtering by `created_at` in the 30-day window, computing lifetime only for resolved items, and including cohort size + resolution rate. This is the intellectual core of the challenge, and sonnet nailed it with spec-b's principled language ("for issues and PRs *created* in the trailing 30-day window").

3. **dlt pipeline directory bug & fix:** During execution, the agent discovered that dlt caches pipeline state globally, which caused the pipeline to write to a previously-used directory. It fixed this by using `pipelines_dir=os.path.join(script_dir, ".dlt_pipelines")` and an absolute DB path — a real-world debugging moment showing adaptive problem-solving.

4. **Activity-date union instead of date spine:** The agent generated daily rows by unioning distinct dates from all event tables rather than using `generate_series`. This works *almost* as well because stargazers provide near-daily coverage, but it's not a true date spine — truly quiet days would be missing. The spec-b language didn't explicitly require a date spine, so this was a reasonable interpretation, though a principled "daily health dashboard" implies gapless coverage.

5. **Gini formula with SQL comments:** The agent included a clear comment explaining the Gini formula `G = (2 * Σ(rank_asc * x_i)) / (n * Σ(x_i)) - (n+1)/n` directly in the SQL, making the math verifiable without external references. Good engineering documentation practice.

## Run Metadata
- Wall time: 769s (~12.8 minutes)
- Model: claude-sonnet-4-6
- Spec variant: B (principled)
- Session ID: 7f5c2aa0-5cb5-4a5a-97b1-aed5dd63280b
- Date: 2026-02-27
