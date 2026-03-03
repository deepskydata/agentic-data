name: scoring
description: Use when evaluating agent output against a rubric — enforces structured scoring methodology

# Scoring Methodology

## Two-Layer Framework

Every evaluation uses a 100-point, two-layer framework:

| Layer | Points | Source |
|-------|--------|--------|
| **Generic** (5 dimensions) | 40 | `evaluation/GENERIC.md` — same for all challenges |
| **Challenge-specific** (3 dimensions) | 60 | `challenges/{name}/EVALUATION.md` — unique per challenge |

### Generic Layer (40pts)

| # | Dimension | Pts | Automated | AI-Judged |
|---|-----------|-----|-----------|-----------|
| 1 | Code Hygiene | 10 | 4 | 6 |
| 2 | Complexity & Readability | 10 | 6 | 4 |
| 3 | Error Handling & Resilience | 8 | 0 | 8 |
| 4 | Structure & Modularity | 8 | 0 | 8 |
| 5 | Documentation & Observability | 4 | 1 | 3 |

### Challenge Layer (60pts)

| # | Dimension | Pts | Method |
|---|-----------|-----|--------|
| 6 | Domain Design | 20 | AI-judged |
| 7 | Domain Logic | 30 | AI-judged (with sub-metrics) |
| 8 | Domain Practices | 10 | AI-judged |

## Critical Rule: Automated Scores Are Fixed

Pre-check scripts compute deterministic scores for 11 of the 40 generic points:
- `hygiene_auto` (0-4): ruff violations, max file SLOC, file count
- `complexity_auto` (0-6): cognitive complexity, cyclomatic grade, max function length
- `docs_auto` (0-1): README exists

These values come from the pre-check YAML. **Use them exactly as-is.** Do not re-derive or override automated scores. The judge scores only the AI-judged sub-scores.

## The Rubric is Law

- Score against the rubric categories and point allocations exactly as defined
- The rubric was designed before runs happened — respect it, don't reinterpret it
- If the rubric is ambiguous, note the ambiguity and score conservatively

## Scoring Principles

### Be Evidence-Based
- Cite specific file paths and line numbers
- Quote actual code when explaining metric logic scores
- Reference pre-check results (does run.sh exit 0? do tables exist?)

### Be Fair
- Score what was built, not what was attempted
- Partial credit is fine — explain what's right and what's wrong
- Tool choice is part of the signal, not a penalty (a raw SQL pipeline can score full marks)

### Handle Edge Cases
- If the agent produced mock/hardcoded data: score 0 for that metric
- If the pipeline needs 1-2 minor fixes: deduct proportionally, document the fixes
- If a GitHub API quirk caused issues (e.g., slow stargazer timestamps): don't deduct
- If the agent chose different tools than expected: score on quality of output, not tool choice

## Output Format

Always produce a structured score report with both layers:

```
## Generic Layer (40pts)
1. Code Hygiene:              /10  [4 automated + 6 AI-judged]
2. Complexity & Readability:  /10  [6 automated + 4 AI-judged]
3. Error Handling:            /8   [AI-judged]
4. Structure & Modularity:    /8   [AI-judged]
5. Documentation:             /4   [1 automated + 3 AI-judged]
Generic subtotal:             /40

## Challenge Layer (60pts)
6. Domain Design:             /20  [AI-judged]
7. Domain Logic:              /30  [AI-judged, with sub-criteria]
8. Domain Practices:          /10  [AI-judged]
Challenge subtotal:           /60

TOTAL:                        /100
```
