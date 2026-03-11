# Infrastructure & Code Quality Principles

## Proven

### Single Responsibility (B3)
> No function should do more than one thing. If you can name three things a function does, it's three functions.

- **Origin:** B3 experiment (2026-03-04), tested alongside Row Completeness and Retry & Backoff
- **Evidence:** haiku-b old had a 296-line `create_marts` god function. New haiku-b has focused dbt models (each does one thing), `paginate_github_api` helper reused across extractors, separate validate.py and recommendations.py. Structure rose 4/8 → 7/8, Complexity rose 6/10 → 8/10.
- **Scoring impact:** +5 pts (Structure +3, Complexity +2). Strongest single-principle contributor.
- **Verdict:** Proven effective on haiku. The concrete formulation ("name three things = three functions") was actionable. No over-decomposition observed.
- **Side effect:** Also eliminated the dbt duplication problem — the old haiku-b duplicated SQL in both dbt and Python. With SRP enforced, the agent committed to dbt for transforms and Python for extraction only.

### Resource Safety (B5)
> Database connections, file handles, and HTTP sessions must use context managers or try/finally. Never rely on scope exit for cleanup.

- **Origin:** B5 experiment (2026-03-04), tested alongside Grain Definition
- **Evidence:** haiku-b used `with RESTClient(...)` context manager, `try/finally` in validate.py and seed_test_data.py. Error Handling went from 4/8 (B3) to 6/8 (B5), with cleanup sub-score improving from 0/2 to 1/2. HTTP sessions used context managers properly, though DuckDB connections still use manual `close()`.
- **Scoring impact:** +2 pts (Error Handling). Partial success — context managers adopted for HTTP but not database connections.
- **Verdict:** Proven effective on haiku. The principle triggered the right pattern for HTTP sessions. DuckDB connections remain manual, possibly because DuckDB's Python API doesn't emphasize context manager usage as strongly. A more explicit formulation might be needed for database-specific cleanup.

### No Dead Code
> Don't build what you won't use. Dead code is a liability, not a safety net.

- **Expected impact:** +2-4 pts (Code Hygiene + Structure).
- **Why needed:** haiku-b created a complete dbt project it never uses. All SQL duplicated in Python.
- **Risk:** Could discourage exploratory code during development. The principle is about the final output.
