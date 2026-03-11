# GitHub Repository Analytics

## What We Want

A local analytics pipeline that gives us a daily health dashboard for open source repositories. We want to track activity, responsiveness, and contributor health over time.

## Repositories

- `evidence-dev/evidence`
- `dlt-hub/dlt`
- `elementary-data/elementary`

## Data Sources

Pull from the GitHub API: commits, pull requests, issues, contributors, stargazers, and repo metadata. Use a GitHub token from `.env` for authentication. Extract at least 12 months of history.

## Pipeline Architecture

This should be a proper data pipeline, not a single script:

- **Extraction** should use a framework that handles API pagination, rate limiting, and schema inference. Don't write raw API loops — use a tool designed for this.
- **Storage** should go through an embedded analytical database. We need to run complex window functions and aggregations efficiently.
- **Transformation** should be SQL-based, using a framework that provides dependency management between models, built-in testing, and lineage tracking. Raw SQL files in a directory are not enough — we want a proper transformation layer where models reference each other declaratively.

Separate extraction from transformation. They are different concerns with different failure modes. Transient failures should not crash the pipeline — network calls should retry with backoff.

## Data Modeling Principle

Null means unknown. Zero means nothing happened. Your output must never confuse the two. Every day in the date range must have a row for every entity, even if nothing happened. Define the grain of each output table before writing any transformation logic.

## Metrics We Want to Report

**Daily activity:** commits, PRs opened/merged/closed, issues opened/closed, new stars, unique contributors

**Trailing 30-day windows:** rolling counts of the above

**Responsiveness (30-day cohort):** for issues and PRs *created* in the trailing 30-day window, what is their average and median lifetime (time to close for issues, time to merge for PRs)? Include cohort size and resolution rate for context.

**Health indicators:** bus factor (contributors covering 50% of recent commits), PR merge rate, and a measure of contribution concentration (e.g. Gini coefficient)

## Output

A single `run.sh` that does extract → transform → validate. Store the final results in a queryable local database. Include a few validation queries we can run to spot-check the results.

## Recommendation

Based on the metrics, write a short recommendation for each repository: can it be recommended for production use within the company? One sentence per repo, supported by 1-2 principles drawn from the data (e.g. responsiveness trends, contributor concentration, maintenance activity).

## Constraints

- Everything runs locally, no external services beyond the GitHub API
- Full refresh is fine, no need for incremental loading
- Keep it simple — no dashboards, no Docker, no orchestration
- No function should do more than one thing. If you can name three things a function does, it's three functions
- Database connections, file handles, and HTTP sessions must use context managers. Never rely on scope exit for cleanup
- Use `uv` for dependency and environment management
