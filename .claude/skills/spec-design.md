name: spec-design
description: Use when designing challenge specifications — enforces the spec gradient methodology

# Spec Design Methodology

## The Gradient

Three specs per challenge, each building on the last:

### Spec A — Tool-Agnostic
**Question:** "What do we want?"

- Describe desired outcomes and metrics
- Name data sources and expected outputs
- Do NOT mention tools, file structures, column names, or testing frameworks
- The agent chooses everything
- Think of this as the napkin sketch you'd give a smart intern

**Anti-patterns:**
- Naming any tool ("use DuckDB", "write dbt models")
- Specifying file structure ("create a `models/` directory")
- Column names ("call it `date_day`")
- Implying a specific approach ("use a date spine")

### Spec B — Principled
**Question:** "What do we want, and what principles should guide the approach?"

- Everything in Spec A
- Add architectural requirements (separation of concerns, testing, idempotency)
- Add data quality principles (without naming specific patterns)
- Add constraints (must handle pagination, must be reproducible)
- Do NOT name specific tools
- Think of this as the brief a good tech lead writes for a mid-level engineer

**The B2 Pattern:**
One well-chosen sentence of principle can match or beat a prescriptive spec. Examples:
- "Null means unknown. Zero means nothing happened." → triggers date spine
- "Your pipeline should be idempotent." → triggers proper state management
- "Metrics should be comparable across time." → triggers consistent methodology

### Spec C — Prescriptive
**Question:** "What do we want, exactly how should it be built?"

- Everything in B
- Name exact tools (dlt, dbt, DuckDB, etc.)
- Specify file structure and naming conventions
- Include column names and data types
- Define exact tests (dbt tests, assertions, row counts)
- Think of this as a technical design doc for a contractor

**Key insight from experiments:** Prescriptive specs only help above a capability threshold. Below that threshold (Haiku), they overwhelm the model — it wastes budget trying to satisfy requirements it can't fulfill.

## The Intellectual Test

Every challenge needs a "discriminator" — a metric or design decision that separates good from great:
- It should require understanding, not just implementation
- The naive approach should be obviously wrong (with hindsight)
- The correct approach should emerge naturally from the right principles

Example: Cohort-based responsiveness vs. naive "average close time"
- Naive: measure lifetime of issues closed today (survivorship bias)
- Correct: define cohort by creation date, measure resolution within cohort

## Rubric Alignment

The spec gradient and rubric must be designed together:
- Spec A should make it possible (but not easy) to score 80+
- Spec B should make it natural to score 85+
- Spec C should make it mechanical to score 90+
- The intellectual discriminator should be scoreable regardless of spec level
