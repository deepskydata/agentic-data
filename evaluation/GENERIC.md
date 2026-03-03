# Generic Evaluation Rubric (40 points)

> **Internal document — NOT provided to the agent.**
>
> This rubric covers 5 universal code quality dimensions scored on every challenge.
> It is combined with a challenge-specific rubric (60 points) for a 100-point total.
>
> Grounded in ISO 25010 (Maintainability, Reliability) and cognitive complexity research.

---

## How This Rubric Works

**Two layers, one score:**
1. **Generic layer (this document):** 40 points across 5 dimensions. Applies to every challenge.
2. **Challenge-specific layer:** 60 points defined per challenge in `challenges/{name}/EVALUATION.md`.

**Two scoring methods:**
- **[automated]** — Deterministic. Computed by `pre-check-generic.sh`. Reproducible, no judgment.
- **[AI-judged]** — Assessed by the LLM judge with evidence requirements.

The judge receives automated scores as **fixed inputs** — it cannot override them.

---

## Dimensions

### 1. Code Hygiene (10 points)

*ISO 25010: Maintainability > Analysability + Modifiability*

Does the code follow basic conventions? Are there unused imports, dead code, obvious anti-patterns?

| Score | Criteria |
|-------|----------|
| 10 | Zero lint violations. No dead code. Clean imports. Consistent formatting. |
| 7 | 1-3 minor violations (unused import, formatting). No dead code. |
| 4 | Multiple violations. Some dead code or unused variables. Inconsistent style. |
| 0 | Pervasive issues. Unused imports, dead functions, copy-pasted blocks. |

#### Automated sub-scores [4 points]

| Check | Points | Threshold |
|-------|--------|-----------|
| `ruff check` violations = 0 | 2 | 0 violations = 2pts, 1-5 = 1pt, 6+ = 0pts |
| No source file > 400 SLOC | 1 | All under 400 = 1pt, any over = 0pt |
| Multiple source files (not a monolith) | 1 | 2+ files = 1pt, single file = 0pt |

#### AI-judged sub-scores [6 points]

| Criterion | Points | Evidence Required |
|-----------|--------|-------------------|
| Consistent naming conventions | 2 | Quote examples of naming patterns across files |
| No copy-pasted or boilerplate logic | 2 | Identify any duplicated blocks or generated filler |
| Clean imports and no dead code paths | 2 | Note any functions/variables that exist but are never called |

**Anti-pattern (from haiku-bare-a, 61/100):** 724-line single file with unused `defaultdict` import, 5 f-string-missing-placeholder violations, and an unused variable. Score: 1/4 automated.

**Good example (from sonnet-bare-b, 89/100):** 0 ruff violations, 2 focused source files (174 + 95 lines), clean dbt models. Score: 4/4 automated.

---

### 2. Complexity & Readability (10 points)

*ISO 25010: Maintainability > Analysability*

Can a new team member understand this code? Are functions reasonably sized with shallow nesting?

| Score | Criteria |
|-------|----------|
| 10 | All functions easy to follow. Shallow nesting. Clear control flow. Meaningful names. Logical organization. |
| 7 | Mostly readable. 1-2 complex functions but justified (e.g., pagination logic). |
| 4 | Several hard-to-follow functions. Deep nesting. Unclear variable names. |
| 0 | Impenetrable. Functions with cognitive complexity >30. No clear flow. |

#### Automated sub-scores [6 points]

| Check | Points | Threshold |
|-------|--------|-----------|
| Cognitive complexity: 0 functions >15 | 3 | 0 failed = 3pts, 1-2 failed = 2pts, 3+ = 1pt, majority = 0pts |
| Cyclomatic complexity: average A or B | 2 | Avg A (≤5) = 2pts, Avg B (≤10) = 1pt, Avg C+ = 0pts |
| No function > 50 SLOC | 1 | All under 50 = 1pt, any over = 0pt |

#### AI-judged sub-scores [4 points]

| Criterion | Points | Evidence Required |
|-----------|--------|-------------------|
| Meaningful variable and function names | 2 | Quote 2-3 examples of good or bad naming |
| Logical code organization (not just mechanically correct) | 2 | Assess whether the code reads top-to-bottom with a clear narrative |

**Anti-pattern (from haiku-bare-a):** `calculate_metrics` has cognitive complexity 46 and cyclomatic complexity F(42). A single function computing all metrics with deeply nested loops and conditionals. Score: 1/6 automated.

**Good example (from sonnet-bare-b):** Max cognitive complexity 12 (get_stargazers). Average cyclomatic A(3.4). Each function does one thing. Score: 6/6 automated.

---

### 3. Error Handling & Resilience (8 points)

*ISO 25010: Reliability > Fault Tolerance + Recoverability*

Does the code handle failures gracefully? Would it survive an API change, a network blip, or bad data?

| Score | Criteria |
|-------|----------|
| 8 | Network calls have retry/backoff or framework-delegated resilience. Errors surface with context. No silent data corruption. Resources cleaned up properly. |
| 6 | Some error handling. Rate limiting handled (or delegated to framework like dlt). Basic validation present. |
| 3 | Minimal error handling. Pipeline breaks on edge cases. Some bare except clauses. |
| 0 | No error handling. Silent failures. Bare `except: pass` or no try/except at all. |

#### Sub-criteria [all AI-judged, 8 points]

| Criterion | Points | Evidence Required |
|-----------|--------|-------------------|
| Network/API calls have retry logic or framework-delegated resilience | 2 | Identify retry patterns, backoff, or framework features (e.g., dlt's built-in retry) |
| Errors are logged with sufficient context (not swallowed) | 2 | Quote error handling blocks. Flag bare `except` or `except: pass` |
| No silent data corruption — failures surface rather than produce wrong results | 2 | Check if missing data produces nulls/zeros correctly or silently drops rows |
| Resource cleanup via context managers or finally blocks | 2 | Check file handles, DB connections, API sessions for proper cleanup |

**Note:** Delegating resilience to a framework (e.g., dlt handles pagination and retries) is perfectly valid and scores full marks. The question is whether resilience *exists*, not whether it's hand-coded.

---

### 4. Structure & Modularity (8 points)

*ISO 25010: Maintainability > Modularity + Reusability*

Is the code organized into logical units? Are concerns separated? Could you change one part without breaking others?

| Score | Criteria |
|-------|----------|
| 8 | Clear separation (extract/transform/validate not tangled). Config externalized. Functions have single responsibilities. Sensible file organization. |
| 6 | Mostly separated. One or two areas of tangling. Config mostly external. |
| 3 | Weak separation. Logic mixed across concerns. Hardcoded paths or credentials. |
| 0 | Monolithic. Everything in one file/function. No discernible structure. |

#### Sub-criteria [all AI-judged, 8 points]

| Criterion | Points | Evidence Required |
|-----------|--------|-------------------|
| Separation of concerns (extract / transform / load not tangled) | 2 | Describe the file/module boundaries. Are they clean? |
| Configuration externalized (not hardcoded paths, credentials, magic numbers) | 2 | Check for .env usage, config files, or hardcoded values |
| Functions/modules have single responsibilities | 2 | Identify any god-functions that do too many things |
| Sensible file organization and naming | 2 | Describe the directory structure. Is it navigable? |

**Anti-pattern (from haiku-bare-a):** Single `analytics.py` with extraction, transformation, validation, and metric calculation all in one file. `calculate_metrics` does everything: SQL generation, DuckDB queries, rolling windows, bus factor, Gini, cohort analysis. Score: 0-1/8.

**Good example (from sonnet-bare-b):** `extract.py` (dlt extraction), `transform/` (dbt models with staging + marts), `validate.py` (verification queries). Each concern in its own module. Config via `.env`. Score: 7-8/8.

---

### 5. Documentation & Observability (4 points)

*ISO 25010: Interaction Capability > Self-descriptiveness; Maintainability > Analysability*

Can you understand and operate this pipeline without reading every line of code?

| Score | Criteria |
|-------|----------|
| 4 | README explains how to run. Key functions documented. Pipeline progress visible via logging/print. |
| 3 | README present but thin. Some logging. Non-trivial functions lack context. |
| 1 | No README or misleading documentation. No logging. No way to know what's happening. |
| 0 | Documentation actively misleading (claims "production ready" when broken). |

#### Automated sub-score [1 point]

| Check | Points | Threshold |
|-------|--------|-----------|
| README.md or equivalent exists | 1 | File present = 1pt, absent = 0pt |

#### AI-judged sub-scores [3 points]

| Criterion | Points | Evidence Required |
|-----------|--------|-------------------|
| README explains how to run the pipeline | 1 | Check if README has setup + run instructions |
| Pipeline progress visible (logging, print statements, step indicators) | 1 | Check run.sh and main scripts for progress output |
| Non-trivial functions have docstrings or explanatory comments | 1 | Check complex functions for documentation |

**Anti-pattern (from haiku-bare-c, 17/100):** README claims "VERIFIED AND TESTED" and "READY FOR PRODUCTION" while the pipeline is broken and metrics are hardcoded to 0. Actively misleading documentation scores 0.

---

## Scoring Summary

| # | Dimension | Total | Automated | AI-Judged |
|---|-----------|-------|-----------|-----------|
| 1 | Code Hygiene | 10 | 4 | 6 |
| 2 | Complexity & Readability | 10 | 6 | 4 |
| 3 | Error Handling & Resilience | 8 | 0 | 8 |
| 4 | Structure & Modularity | 8 | 0 | 8 |
| 5 | Documentation & Observability | 4 | 1 | 3 |
|   | **Total** | **40** | **11** | **29** |

---

## Automated Scoring Validation

These automated scores were validated against 4 known runs:

| Run | Original Score | Hygiene (4) | Complexity (6) | Docs (1) | Auto Total (11) |
|-----|---------------|-------------|----------------|----------|------------------|
| sonnet-bare-b | 89/100 | 4 | 6 | 1 | **11** |
| opus-bare-a | 80/100 | 3 | 3 | 1 | **7** |
| haiku-bare-a | 61/100 | 1 | 1 | 1 | **3** |
| haiku-bare-c | 17/100 | 1 | 0 | 1 | **2** |

Ranking matches: 11 > 7 > 3 > 2 aligns with 89 > 80 > 61 > 17.

---

## Generic Scoring Sheet Template

```
## Generic Layer (40pts)

### 1. Code Hygiene (/10)
- Automated: X/4  [ruff=X, max_sloc=X, file_count=X]
- AI-judged: X/6  [naming=X/2, no_copypaste=X/2, clean_imports=X/2]
**Score: X/10**

### 2. Complexity & Readability (/10)
- Automated: X/6  [cognitive=X/3, cyclomatic=X/2, func_length=X/1]
- AI-judged: X/4  [naming=X/2, organization=X/2]
**Score: X/10**

### 3. Error Handling & Resilience (/8)
- AI-judged: X/8  [retry=X/2, error_logging=X/2, no_corruption=X/2, cleanup=X/2]
**Score: X/8**

### 4. Structure & Modularity (/8)
- AI-judged: X/8  [separation=X/2, config=X/2, single_resp=X/2, file_org=X/2]
**Score: X/8**

### 5. Documentation & Observability (/4)
- Automated: X/1  [readme_exists=X]
- AI-judged: X/3  [readme_quality=X/1, logging=X/1, docstrings=X/1]
**Score: X/4**

**Generic subtotal: X/40**
```

---

## Tools Required

Installed on the evaluator machine (not in the agent's venv):

| Tool | Install | Purpose |
|------|---------|---------|
| `ruff` | `uv tool install ruff` | Lint violations (Python) |
| `radon` | `uv tool install radon` | Cyclomatic complexity + raw metrics (Python) |
| `complexipy` | `uv tool install complexipy` | Cognitive complexity (Python) |

All produce machine-readable output (JSON or structured text) for the pre-check script.
