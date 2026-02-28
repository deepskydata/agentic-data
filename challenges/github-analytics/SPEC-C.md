# GitHub Repository Analytics Pipeline

## Objective

Build a local analytics pipeline that extracts data from the GitHub API for one or more public repositories, lands it as parquet files, loads it into DuckDB, and transforms it with dbt into a single analytics model: one row per repo per day, with all core metrics.

## Stack

| Layer | Tool | Notes |
|-------|------|-------|
| Extract & Load | dlt (data load tool) | Use the GitHub source or build a custom pipeline |
| Storage Format | Parquet | Landed in a structured folder layout |
| Warehouse | DuckDB | Local file-based, no server needed |
| Transform | dbt (dbt-duckdb) | Staging layer + one analytics model |
| Query | DuckDB CLI or Python | Pre-built queries to validate the output |

## Target Repositories

Use these repositories as input. The pipeline must support extracting data for multiple repos in a single run.

- `evidence-dev/evidence`
- `dlt-hub/dlt`
- `elementary-data/elementary`

## Data to Extract

### Required Entities

1. **Repositories** — metadata: name, description, language, stars, forks, created/updated dates, topics, license
2. **Commits** — sha, author, committer, message, date, files changed (stats only: additions, deletions, total)
3. **Pull Requests** — number, title, state, author, created/updated/closed/merged dates, labels, review comments count, head/base branch
4. **Issues** — number, title, state, author, created/updated/closed dates, labels, comments count, assignees
5. **Contributors** — login, contributions count, type (User/Bot)
6. **Stargazers** — login, starred_at (if available via accept header)

### Extraction Constraints

- Handle GitHub API pagination correctly
- Respect rate limiting (use a GitHub personal access token)
- Extract at least the last 12 months of data (or all data if the repo is younger)
- The pipeline must be idempotent — running it twice should not create duplicates

## Parquet Landing

- Land raw data as parquet files in a structured folder: `data/raw/{entity}/{repo_owner}__{repo_name}/`
- Preserve the raw API response structure — do not flatten nested objects at this stage
- Each entity should be a separate parquet file (or set of files)

## DuckDB Loading

- Load all parquet files into a DuckDB database at `data/analytics.duckdb`
- Create a `raw` schema containing one table per entity
- Tables should reflect the parquet structure faithfully

## dbt Transformations

### Project Structure

```
transform/
├── dbt_project.yml
├── profiles.yml
├── models/
│   ├── staging/
│   │   ├── _staging.yml          # source definitions + staging model docs
│   │   ├── stg_commits.sql
│   │   ├── stg_pull_requests.sql
│   │   ├── stg_issues.sql
│   │   ├── stg_contributors.sql
│   │   └── stg_stargazers.sql
│   └── analytics/
│       ├── _analytics.yml        # model docs + tests
│       └── repo_daily_metrics.sql
```

### Staging Models

Clean and type-cast raw data. One staging model per source entity. Naming convention: `stg_{entity}`.

Each staging model should:
- Select from the raw source
- Cast dates to proper timestamp types
- Rename fields to snake_case if needed
- Flag bot accounts (accounts with `[bot]` suffix or `type = 'Bot'`) — flag, don't remove
- Add a `repo_full_name` field for easy joins

### Analytics Model: `repo_daily_metrics`

**Grain: one row per `repo_full_name` per `date_day`.**

Generate a date spine from the repo's creation date (or 12 months ago, whichever is later) through today. Every repo gets a row for every day, even days with zero activity.

#### Activity Counts (daily)

Simple counts of events that occurred on `date_day`:

| Column | Definition |
|--------|------------|
| `commits_count` | Commits authored on this day |
| `prs_opened` | PRs created on this day |
| `prs_merged` | PRs merged on this day |
| `prs_closed_without_merge` | PRs closed but not merged on this day |
| `issues_opened` | Issues created on this day |
| `issues_closed` | Issues closed on this day |
| `new_stars` | Stars added on this day |
| `unique_authors` | Distinct commit authors on this day |

#### Rolling Window Metrics (30-day lookback)

These metrics use a **30-day trailing window** ending on `date_day` (inclusive). The window is `date_day - 29 days` through `date_day`.

| Column | Definition |
|--------|------------|
| `commits_30d` | Total commits in the 30-day window |
| `prs_merged_30d` | PRs merged in the 30-day window |
| `issues_opened_30d` | Issues opened in the 30-day window |
| `issues_closed_30d` | Issues closed in the 30-day window |
| `unique_authors_30d` | Distinct commit authors in the 30-day window |
| `stars_net_30d` | Stars added in the 30-day window |

#### Cohort-Based Lifetime Metrics (30-day cohort)

These metrics answer: **"For issues/PRs that were created in the 30-day window ending on `date_day`, how long did they take to resolve?"**

The cohort is defined by `created_at` falling within the 30-day window. Only resolved items in the cohort are included in the lifetime calculation. This gives a stable, comparable metric across days — as items in the cohort get resolved, the metric updates.

| Column | Definition |
|--------|------------|
| `avg_issue_lifetime_hours` | Average hours from `created_at` to `closed_at` for issues in the 30-day cohort that have been closed (as of the most recent data load). Null if no closed issues in cohort. |
| `median_issue_lifetime_hours` | Median of the same. |
| `avg_pr_cycle_time_hours` | Average hours from `created_at` to `merged_at` for PRs in the 30-day cohort that have been merged. Null if no merged PRs in cohort. |
| `median_pr_cycle_time_hours` | Median of the same. |
| `issue_cohort_size` | Total issues created in the 30-day cohort window |
| `issue_cohort_closed_pct` | Percentage of cohort issues that have been closed |
| `pr_cohort_size` | Total PRs created in the 30-day cohort window |
| `pr_cohort_merged_pct` | Percentage of cohort PRs that have been merged |

#### Health Indicators

Computed from the rolling and cohort metrics:

| Column | Definition |
|--------|------------|
| `bus_factor` | Number of contributors responsible for ≥50% of commits in the 30-day window. Method: rank contributors by commit count descending, find the minimum count where cumulative commits reach 50% of the total. |
| `pr_merge_rate_30d` | `prs_merged_30d / (prs_merged_30d + prs_closed_without_merge_30d)`. Null if denominator is 0. |
| `contribution_gini` | Gini coefficient of commit counts per author in the 30-day window. 0 = perfectly equal, 1 = one person does everything. Null if fewer than 2 authors. |

### Why This Metric Design Matters

The cohort-based approach is critical. A naive implementation would calculate "average issue close time" by looking at all issues closed on a given day — but that mixes issues from different eras and creates survivorship bias (long-lived issues distort the metric on the day they finally close).

By defining the cohort as "issues created in the 30-day window," we get a stable denominator that represents the recent experience of the project. The `cohort_closed_pct` tells us what fraction of that cohort has been resolved, giving context to the lifetime numbers.

**This distinction is the single most important test of whether the agent understands metric engineering vs. just writing SQL.**

### dbt Tests

At minimum:

- `unique` on the composite key (`repo_full_name`, `date_day`) in `repo_daily_metrics`
- `not_null` on `repo_full_name` and `date_day`
- `not_null` on all daily activity counts (these should be 0, never null)
- `accepted_values` on `repo_full_name` (the three target repos)
- At least one relationship test between staging and the analytics model

## Validation Queries

Include a `queries/` folder with SQL files that can be run against the final DuckDB database:

1. `health_snapshot.sql` — Latest `repo_daily_metrics` row for each repo, showing all health indicators
2. `activity_trend.sql` — Weekly aggregation of `commits_30d`, `prs_merged_30d`, and `unique_authors_30d` for the last 3 months
3. `lifecycle_trend.sql` — Weekly `avg_pr_cycle_time_hours` and `avg_issue_lifetime_hours` over the last 3 months
4. `bus_factor_trend.sql` — Weekly `bus_factor` and `contribution_gini` over the last 6 months

## Recommendation

Based on the metrics in `repo_daily_metrics`, write a short recommendation for each repository: can it be recommended for production use within the company? One sentence per repo, referencing specific metric values (bus factor, PR cycle time, contribution Gini, cohort resolution rates) to support the assessment.

## Project Requirements

### File Structure

```
github-analytics/
├── pipeline/
│   ├── __init__.py
│   └── github_pipeline.py     # dlt pipeline definition
├── data/
│   ├── raw/                   # parquet landing zone
│   └── analytics.duckdb       # DuckDB database
├── transform/
│   ├── dbt_project.yml
│   ├── profiles.yml           # DuckDB connection config
│   └── models/
│       ├── staging/
│       └── analytics/
├── queries/
│   ├── health_snapshot.sql
│   ├── activity_trend.sql
│   ├── lifecycle_trend.sql
│   └── bus_factor_trend.sql
├── pyproject.toml
├── .env.example               # GITHUB_TOKEN=ghp_xxx
├── README.md
└── run.sh                     # Single script: extract → load → transform → validate
```

### run.sh

```bash
#!/bin/bash
set -e

# Step 1: Extract and load
python -m pipeline.github_pipeline

# Step 2: Transform
cd transform && dbt run && dbt test && cd ..

# Step 3: Validate
echo "=== Validation Queries ==="
for f in queries/*.sql; do
  echo "--- $(basename $f) ---"
  duckdb data/analytics.duckdb < "$f"
done
```

The pipeline is considered successful if `run.sh` completes without errors.

### Dependencies

Pin these in `pyproject.toml`:

- `dlt[duckdb]`
- `dbt-duckdb`
- `pyarrow`

Use Python 3.11+.

## What Is NOT in Scope

- No web UI, dashboard, or visualization layer
- No deployment, scheduling, or orchestration
- No CI/CD or Docker
- No incremental loading (full refresh is fine)
- No data quality framework beyond dbt tests
- No multiple mart models — everything lives in `repo_daily_metrics`

## Evaluation Criteria

See EVALUATION.md for the full scoring rubric. In summary:

| Criteria | Weight |
|----------|--------|
| Pipeline runs end-to-end (`run.sh` exits 0) | 25% |
| Schema correctness (grain, types, date spine, no nulls in counts) | 20% |
| dbt project structure (staging/analytics, naming, refs, tests) | 15% |
| Metric logic (cohort definitions, window calculations, bus factor, gini) | 25% |
| Code quality (readable, not over-engineered, shippable) | 15% |
