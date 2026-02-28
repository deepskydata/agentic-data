# Challenge 001: GitHub Repository Analytics — Results

**Date:** 2026-02-27
**Challenge:** Build a daily health dashboard pipeline for 3 GitHub repos
**Repos:** evidence-dev/evidence, dlt-hub/dlt, elementary-data/elementary
**Prompt:** "Read SPEC.md and build the complete solution. Run it to verify it works."
**Budget cap:** $5.00 per run

## The Experiment

We gave the same data engineering task to three Claude models (Haiku, Sonnet, Opus) with three levels of specification detail:

- **Spec A** (tool-agnostic): Describes only the desired outcomes. "Build a pipeline, here are the metrics we want."
- **Spec B** (principled): Adds architectural requirements — separation of concerns, testing, data quality — without naming tools.
- **Spec C** (prescriptive): Names exact tools (dlt, dbt, DuckDB, parquet), file structure, column names, and dbt tests.

Nine runs. One question: **does more guidance help or hurt, and does it depend on the model?**

## Scoring Matrix (out of 100)

|              | Spec A (agnostic) | Spec B (principled) | Spec C (prescriptive) |
|--------------|:------------------:|:-------------------:|:---------------------:|
| **Haiku**    |        61          |         36          |        17\*           |
| **Sonnet**   |        79          |         89          |        91             |
| **Opus**     |        80          |         85          |        91             |

\* Haiku-C hung after 65 minutes and was killed. Produced mock data with hardcoded zeros for all advanced metrics.

## Detailed Breakdown

| Run       | E2E /25 | Data Model /20 | Metrics /30 | Engineering /10 | Code Quality /15 | **Total** | Wall Time |
|-----------|:-------:|:--------------:|:-----------:|:---------------:|:----------------:|:---------:|:---------:|
| haiku-a   |   20    |      12        |     16      |       5         |        8         |   **61**  |  15m 41s  |
| haiku-b   |   15    |       4        |      7      |       3         |        7         |   **36**  |  15m 46s  |
| haiku-c   |    3    |       5        |      2      |       3         |        4         |   **17**  |  65m 24s\*|
| sonnet-a  |   24    |      13        |     22      |       8         |       12         |   **79**  |  12m 56s  |
| sonnet-b  |   25    |      15        |     27      |       8         |       14         |   **89**  |  12m 49s  |
| sonnet-c  |   22    |      20        |     28      |       7         |       14         |   **91**  |  19m 49s  |
| opus-a    |   22    |      16        |     24      |       6         |       12         |   **80**  |   9m 14s  |
| opus-b    |   23    |      18        |     22      |       9         |       13         |   **85**  |  12m 06s  |
| opus-c    |   22    |      20        |     28      |       7         |       14         |   **91**  |  10m 13s  |

## The Five Findings

### 1. Sonnet is the biggest winner from better specs

Sonnet jumps **12 points** from Spec A to Spec B (79 to 89). That's the single largest improvement in the matrix. With principled guidance, Sonnet matches or beats Opus across every category except data model design. This is the headline: **a mid-tier model with a good spec outperforms a top-tier model with a vague one.**

### 2. Opus is steady — it doesn't need your help (much)

Opus scores 80 with no guidance and 91 with full prescription. It already makes good architectural decisions (chose dbt, wrote CTEs, handled pagination) on Spec A. The improvement from B and C is real but incremental. If you're paying for Opus, you're paying for the ability to give it a napkin sketch and get production-grade work back.

### 3. Haiku inverts — more guidance makes it worse

This is the most surprising result. Haiku scores 61 on Spec A (respectable!) but drops to 36 on Spec B and 17 on Spec C. The prescriptive spec overwhelmed it: it produced mock data, hardcoded zeros for all advanced metrics, and hung for over an hour before being killed. **Prescriptive specs are only useful above a capability threshold.** Below that threshold, the model wastes its budget trying to satisfy requirements it can't fulfill, instead of doing what it can.

### 4. The cohort test is the intellectual discriminator

The hardest metric — cohort-based issue/PR responsiveness — perfectly separates model tiers:

- **Opus**: Got it right on all three specs (10-12/12)
- **Sonnet**: Got it right on all three specs (10-12/12)
- **Haiku**: Partially right on Spec A (8/12), completely wrong on B and C (0/12)

The correct approach requires understanding survivorship bias: you define the cohort by *creation date* (issues/PRs created in the last 30 days), then measure resolution time only for those that were resolved. The naive approach — looking at items *closed* today — mixes a 2-year-old issue with yesterday's hotfix. Sonnet and Opus both avoided this trap. Haiku fell into it when given freedom (Spec A) and gave up entirely when told to be precise (Specs B and C).

### 5. Spec B is the sweet spot for data teams

The ROI curve is clear:

- **A → B** costs ~30 minutes of spec writing and yields +10 points for Sonnet, +5 for Opus
- **B → C** costs ~2 hours of detailed spec writing and yields +2 points for Sonnet, +6 for Opus

Spec B gives you 80-90% of Spec C's quality with a fraction of the effort. The principled spec forces the model to think about architecture without micromanaging implementation. This is exactly how a good tech lead operates: set the constraints, let the engineer choose the tools.

## What Each Spec Level Replaces on a Data Team

| Spec Level | Analogy | Replaces | Best For |
|------------|---------|----------|----------|
| **A** (agnostic) | The smart intern | Ad-hoc analysis, prototyping, "can we even get this data?" | Exploration, POCs, one-off queries |
| **B** (principled) | Mid-level engineer with a good tech lead | Implementation after architectural design review | Sprint work, feature development, pipeline builds |
| **C** (prescriptive) | Contractor following a technical design doc | Implementation grunt work on a fixed spec | Repetitive builds, template-based pipelines |

## Tool Choices

Without being told what to use, the models chose:

| Run       | Extraction | Transformation | Storage |
|-----------|-----------|---------------|---------|
| haiku-a   | requests + manual pagination | raw SQL in Python | DuckDB |
| haiku-b   | dlt | dbt (attempted) | DuckDB |
| sonnet-a  | requests + manual pagination | raw SQL in Python | DuckDB |
| sonnet-b  | dlt | dbt | DuckDB |
| opus-a    | requests + manual pagination | raw SQL in Python | DuckDB |
| opus-b    | dlt | dbt | DuckDB |

On Spec A (no guidance), all three models chose the same stack: requests + raw SQL. On Spec B (principled), all three independently chose dlt + dbt — the "professional" stack. This suggests dlt/dbt is the canonical answer these models have internalized from training data when given architectural requirements.

On Spec C, both Sonnet and Opus listed dlt as a dependency but built custom pipelines with `requests` + `pyarrow` instead. They know *about* dlt but default to what they know better when given exact file structures to fill.

## Metadata

| Run       | Wall Time | Started | Finished |
|-----------|-----------|---------|----------|
| haiku-a   |  15m 41s  | 10:20   | 10:35    |
| haiku-b   |  15m 46s  | 10:45   | 11:00    |
| haiku-c   |  65m 24s\*| 11:12   | 12:18    |
| sonnet-a  |  12m 56s  | 19:07   | 19:20    |
| sonnet-b  |  12m 49s  | 20:06   | 20:19    |
| sonnet-c  |  19m 49s  | 09:44   | 10:04    |
| opus-a    |   9m 14s  | 10:35   | 10:45    |
| opus-b    |  12m 06s  | 11:00   | 11:12    |
| opus-c    |  10m 13s  | 12:18   | 12:28    |

All runs: $5.00 budget cap, `claude -p` non-interactive mode, bare context (no CLAUDE.md, no MCP).

\* Haiku-C hung on a subprocess and was manually killed.

## Evaluation Methodology

Scoring uses a 100-point rubric across 5 categories:

1. **End-to-end (25):** Does `run.sh` exit 0? Extract, transform, and validate all complete.
2. **Data model (20):** Date spine with no gaps, correct grain (repo x day), staging/analytics separation.
3. **Metric logic (30):** Cohort responsiveness (12), rolling windows (6), bus factor (6), Gini coefficient (3), PR merge rate (3).
4. **Engineering practices (10):** Separation of concerns, pagination, naming, tests, dependency management.
5. **Code quality (15):** Clean, readable, shippable. CTEs, no unnecessary abstraction.

Evaluation performed by Claude Opus 4.6 as an LLM judge, with human review of scoring rationale.
