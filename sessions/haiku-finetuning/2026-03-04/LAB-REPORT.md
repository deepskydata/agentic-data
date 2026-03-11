# Lab Report: Improving AI Agent Performance Through Principle Engineering

**Date:** 2026-03-04

**Model:** Claude Haiku 3.5
**Task:** GitHub Analytics — build a data pipeline from the GitHub API to a DuckDB warehouse with dbt models, computing metrics like bus factor, Gini coefficient, cohort responsiveness, and rolling windows.

---

## Question

Can we systematically improve an AI coding agent's output quality by adding carefully chosen one-sentence principles to its specification?

## Method

We use a reproducible framework where AI agents receive a specification and build a complete data engineering project from scratch, with a hard $5 budget cap. Output is scored on a 100-point rubric: 40 points for generic code quality (hygiene, complexity, error handling, structure, documentation) and 60 points for domain-specific correctness (data model design, metric logic, engineering practices).

Starting from a baseline score of 60/100, we iteratively added principles to the spec and measured their scoring impact across four experiment rounds.

## Results

| Round | Principles | Count | Score | Delta |
|-------|-----------|-------|-------|-------|
| **B2** | Null vs Zero | 1 | **60** | baseline |
| **B3** | + Row Completeness, Single Responsibility, Retry & Backoff | 4 | **77** | +17 |
| **B4** | + Framework Adherence, Edge Case Nulls, Test Known Data, Resource Safety, Grain Definition | 9 | **61** | -16 |
| **B5** | Removed 3 toxic principles, kept 6 | 6 | **84** | +23 vs B4, +7 vs B3 |

### The principles that worked (structural)

These shape *what* the agent builds. Each translates directly to a specific code pattern.

| Principle | Exact wording | Effect |
|-----------|--------------|--------|
| Null vs Zero | "Null means unknown. Zero means nothing happened. Your output must never confuse the two." | Triggered date spine and COALESCE patterns |
| Row Completeness | "Every day in the date range must have a row for every entity, even if nothing happened." | Dense output with `generate_series` date spine |
| Single Responsibility | "No function should do more than one thing. If you can name three things a function does, it's three functions." | Clean file separation, focused functions, eliminated god-function anti-pattern |
| Grain Definition | "Define the grain of each output table before writing any transformation logic." | Correct repo×day grain, 366 rows/repo instead of 101 |
| Resource Safety | "Database connections, file handles, and HTTP sessions must use context managers. Never rely on scope exit for cleanup." | `with RESTClient(...)`, `try/finally` patterns |

### The principles that failed (toxic)

These describe meta-qualities rather than domain constraints. The agent couldn't translate them into specific actions.

| Principle | What went wrong |
|-----------|----------------|
| Framework Adherence — "If you choose a framework, use it end-to-end." | Agent thrashed between sqlmesh and dlt, wasting budget trying to prove compliance instead of building the pipeline. Largest negative impact: estimated -10 to -16 points. |
| Edge Case Nulls — "When a metric is undefined, return null." | Chilling effect — agent dropped Gini coefficient entirely rather than implementing it with edge case handling. |
| Test Known Data — "Write tests against hand-counted expected values." | Consumed remaining budget on test scaffolding before core pipeline was finished. |

## Key Findings

### 1. Principle quality matters more than quantity

B5 (6 principles, score 84) > B3 (4 principles, score 77) > B4 (9 principles, score 61). More principles is not better. The wrong principles actively destroy performance — one toxic principle can erase the gains from three good ones.

### 2. Principles fall into two categories

**Structural principles** constrain the shape of the solution. They have mechanical implications — "define the grain" means writing a specific CTE. These work reliably because the translation from principle to code is direct.

**Meta-quality principles** describe how to be a good engineer. "Handle edge cases" or "use the framework end-to-end" could trigger dozens of different behaviors. The agent can't distinguish which interpretation is correct, so it either over-applies (Framework Adherence → thrashing) or avoids the problem entirely (Edge Case Nulls → dropping features).

### 3. Removing bad principles is worth more than adding good ones

The B4→B5 transition (removing 3 toxic principles) was worth +23 points. The B2→B3 transition (adding 3 structural principles) was worth +17 points. Curation beats accumulation.

### 4. The litmus test for a good principle

Before adding a principle to a spec, ask:

1. **Does it describe the domain or the code?** Domain principles translate reliably. Meta-quality principles create anxiety.
2. **Does it have a mechanical implication?** Can you point to the specific code pattern it should produce?
3. **Can you name the one thing the agent will do differently?** If the principle could trigger five different behaviors, it's too vague.

## Score Breakdown: Best Run (B5, 84/100)

```
Generic Layer (40pts)
  Code Hygiene:              8/10   [3 automated + 5 AI-judged]
  Complexity & Readability:  8/10   [4 automated + 4 AI-judged]
  Error Handling:            6/8    [AI-judged]
  Structure & Modularity:    8/8    [AI-judged]
  Documentation:             2/4    [1 automated + 1 AI-judged]
  Generic subtotal:          32/40

Challenge Layer (60pts)
  Domain Design:             18/20  [AI-judged]
  Domain Logic:              26/30  [AI-judged]
  Domain Practices:          8/10   [AI-judged]
  Challenge subtotal:        52/60

TOTAL:                       84/100
```

## Conclusion

A well-chosen set of 5-6 structural principles — each one sentence long — improved Haiku's score from 60 to 84 on a complex data engineering task. The total word count of these principles is under 100 words. The key insight is that principle engineering is a curation problem, not a generation problem: the spec author's job is to select the few principles that constrain the solution toward correctness, not to write every good principle they can think of.

---

*Part of the [Agentic Data](https://github.com/timovetter/agentic-data) project — a reproducible framework for comparing AI coding agents on real data engineering tasks.*
