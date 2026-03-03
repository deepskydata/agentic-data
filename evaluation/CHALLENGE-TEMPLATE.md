# {Challenge Name}: Evaluation Rubric (60 points)

> **Internal document — NOT provided to the agent.**
>
> This rubric covers the **challenge-specific** 60 points.
> The generic 40 points (code hygiene, complexity, resilience, structure, documentation)
> are scored separately via `evaluation/GENERIC.md`.
>
> **Combined total: 40 generic + 60 challenge-specific = 100 points.**

---

## 1. Domain Design (20 points)

*How well did the agent design the data model for this specific challenge?*

<!-- Define what "good design" means for YOUR challenge. Examples: -->
<!-- - For a pipeline challenge: grain choice, schema design, staging/analytics separation -->
<!-- - For an analytics challenge: metric definitions, dimension modeling -->
<!-- - For an integration challenge: API mapping, entity resolution -->

| Score | Criteria |
|-------|----------|
| 20 | [Describe ideal design — clean grain, correct abstractions, clear separation] |
| 15 | [Describe good-with-gaps — reasonable but with minor issues] |
| 10 | [Describe workable-but-messy — functional but needs rework] |
| 5 | [Describe questionable — would require significant redesign] |
| 0 | [Describe failure — no coherent design] |

**What "good" looks like:**
<!-- List 3-5 concrete criteria specific to this challenge -->
- [Criterion 1]
- [Criterion 2]
- [Criterion 3]

---

## 2. Domain Logic (30 points)

*This is the intellectual test. How well did the agent implement the core logic?*

Break this into sub-metrics that test specific capabilities. Each sub-metric should
have a clear correct/naive/wrong spectrum. The total must sum to 30.

<!-- Example sub-metric structure (from github-analytics): -->

### {Sub-metric 1} ({X} points)

<!-- The most important/difficult sub-metric gets the most points -->

| Score | Criteria |
|-------|----------|
| {X} | [Correct approach — describe what "right" looks like] |
| {X/2} | [Attempted but flawed — describe common mistakes] |
| {X/4} | [Naive approach — describe the obvious-but-wrong solution] |
| 0 | [Missing or fundamentally wrong] |

**Why this matters:** [Explain why the correct approach is non-obvious and what it tests]

### {Sub-metric 2} ({Y} points)

| Score | Criteria |
|-------|----------|
| {Y} | [Correct] |
| {Y/2} | [Attempted but flawed] |
| 0 | [Missing] |

<!-- Add more sub-metrics as needed. Points must total 30. -->
<!-- Guideline: 2-6 sub-metrics. The hardest gets 8-12 points. -->

---

## 3. Domain Practices (10 points)

*Challenge-specific engineering concerns beyond generic code quality.*

<!-- These are engineering practices specific to the DOMAIN of this challenge. -->
<!-- Generic practices (naming, modularity, error handling) are covered by GENERIC.md. -->
<!-- Examples: -->
<!-- - API challenge: pagination, rate limiting, authentication handling -->
<!-- - Data pipeline: idempotency, incremental loading, schema evolution -->
<!-- - ML challenge: reproducibility, experiment tracking, data versioning -->

| Score | Criteria |
|-------|----------|
| 10 | [Domain-specific best practices fully applied] |
| 7 | [Mostly good with minor gaps] |
| 4 | [Works but missing key domain practices] |
| 0 | [No domain-appropriate engineering] |

**Tool choice note:** Tool choice is part of the signal. Note what the agent chose and why.
A well-structured raw approach can score full marks; a poorly-applied framework cannot.

---

## Challenge-Specific Pre-Checks

<!-- Define what your challenges/{name}/pre-check.sh should verify. -->
<!-- These are deterministic facts fed to the LLM judge, not scores. -->

**Suggested checks for this challenge:**
- [ ] [Check 1 — e.g., "DuckDB tables exist with >0 rows"]
- [ ] [Check 2 — e.g., "grep for 'cohort' in SQL files"]
- [ ] [Check 3 — e.g., "count dbt models"]

---

## Combined Scoring Sheet

```
Run: {challenge}/{model}-{spec}
Model: [haiku/sonnet/opus]
Spec: [a/b/c]
Date: YYYY-MM-DD

## Generic Layer (40pts)
1. Code Hygiene:              /10  [4 automated + 6 AI-judged]
2. Complexity & Readability:  /10  [6 automated + 4 AI-judged]
3. Error Handling:            /8   [AI-judged]
4. Structure & Modularity:    /8   [AI-judged]
5. Documentation:             /4   [1 automated + 3 AI-judged]
Generic subtotal:             /40

## Challenge Layer (60pts)
6. Domain Design:             /20  [AI-judged]
7. Domain Logic:              /30  [AI-judged]
   - {Sub-metric 1}:          /{X}
   - {Sub-metric 2}:          /{Y}
   - ...
8. Domain Practices:          /10  [AI-judged]
Challenge subtotal:           /60

TOTAL:                        /100

## Metadata
- Turns: [count]
- Tokens (approx): [in/out]
- Cost: $X.XX
- Wall time: Xm

## Observations
-
```

---

## Authoring Checklist

When writing a new challenge-specific rubric:

- [ ] Domain Design: defined "good grain" or equivalent for this challenge
- [ ] Domain Logic: 2-6 sub-metrics totaling 30 points
- [ ] Domain Logic: hardest sub-metric tests something non-obvious (intellectual discriminator)
- [ ] Domain Logic: each sub-metric has a correct/naive/wrong spectrum
- [ ] Domain Practices: specific to this challenge's domain (not generic code quality)
- [ ] Pre-checks: listed deterministic checks for `challenges/{name}/pre-check.sh`
- [ ] Points total exactly 60
