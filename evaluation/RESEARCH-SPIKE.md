# Research Spike: Automated Tooling for Generic Scoring

> Tested 2026-03-03 against 4 runs from the github-analytics challenge.

## Test Subjects

| Run | Score | Structure | Key Trait |
|-----|-------|-----------|-----------|
| **sonnet-bare-b** | 89/100 | dlt extract.py + dbt SQL models + validate.py | Clean separation, best practice |
| **opus-bare-a** | 80/100 | extract.py + transform.py + validate.py | Good separation, no dbt |
| **haiku-bare-a** | 61/100 | Single 724-line analytics.py | Everything in one file |
| **haiku-bare-c** | 17/100 | pipeline/github_pipeline.py (319 lines) | Broken, hardcoded zeros |

---

## Tool Results

### 1. Radon — Cyclomatic Complexity

| Run | Avg Grade | Worst Function | Worst Score |
|-----|-----------|----------------|-------------|
| sonnet-bare-b | **A (3.4)** | get_stargazers | B (6) |
| opus-bare-a | **B (5.5)** | validate | D (28) |
| haiku-bare-a | **C (12.8)** | calculate_metrics | F (42) |
| haiku-bare-c | **B (8.0)** | load_github_data | C (12) |

**Verdict: KEEP.** Strong discriminator. Average grade maps cleanly to run quality. The F-grade `calculate_metrics` (CC=42) in haiku-bare-a is exactly the kind of spaghetti we want to penalize. Note: opus-bare-a's `validate` function (D=28) is a single validation function with many checks — less problematic than haiku's monolithic logic.

**Proposed scoring:**
- Average A (CC <= 5): full points
- Average B (CC <= 10): moderate deduction
- Average C+ (CC > 10): significant deduction
- Any function F (CC >= 41): flag as anti-pattern

---

### 2. Complexipy — Cognitive Complexity

| Run | Functions Failing (>15) | Max Score | Total Failed |
|-----|------------------------|-----------|--------------|
| sonnet-bare-b | **0** | 12 | 0/8 |
| opus-bare-a | **2** (paginate=20, validate=19) | 20 | 2/12 |
| haiku-bare-a | **3** (calculate_metrics=46, validate=24, extract=16) | 46 | 3/6 |
| haiku-bare-c | **6** (all except get_repo_metadata) | 26 | 6/7 |

**Verdict: KEEP — best discriminator.** Cognitive complexity captures human comprehension difficulty better than cyclomatic complexity. The results map perfectly to run quality:
- sonnet-bare-b: 0 failures = easy to understand
- haiku-bare-c: 6/7 failures = nearly every function is hard to follow

**Key insight:** Cognitive complexity penalizes nesting depth, which is exactly what makes spaghetti code hard to maintain. `calculate_metrics` (CC=46) has deeply nested loops with conditional branches — the quintessential "new hire can't understand this" pattern.

**Proposed scoring:**
- 0 functions failing: full points
- 1-2 functions failing: moderate deduction
- 3+ functions failing: significant deduction
- Any function >30: flag as anti-pattern

---

### 3. Ruff — Lint Violations

| Run | Errors | Breakdown |
|-----|--------|-----------|
| sonnet-bare-b | **0** | Clean |
| opus-bare-a | **2** | 1 unused-import, 1 f-string-missing-placeholders |
| haiku-bare-a | **8** | 5 f-string-missing-placeholders, 2 unused-import, 1 unused-variable |
| haiku-bare-c | **7** | 6 f-string-missing-placeholders, 1 unused-import |

**Verdict: KEEP but low weight.** Ruff produces clean signal (0 vs 8) but the violations are minor (unused imports, f-string issues). These indicate sloppiness rather than structural problems. Useful as a hygiene check, not a quality discriminator.

**Proposed scoring:**
- 0 violations: full points
- 1-5 violations: minor deduction
- 6+ violations: moderate deduction

---

### 4. Vulture — Dead Code Detection

| Run | Findings |
|-----|----------|
| sonnet-bare-b | **0** |
| opus-bare-a | **0** |
| haiku-bare-a | **1** (unused import `defaultdict`) |
| haiku-bare-c | not tested (overlaps with ruff) |

**Verdict: DROP.** Too little signal. Overlaps almost entirely with ruff's `F401` (unused-import) detection. Not worth the overhead of a separate tool.

---

### 5. SQLFluff — SQL Lint

Tested on sonnet-bare-b (the only run with SQL files):

| Violation | Count | Type |
|-----------|-------|------|
| LT01 (spacing) | 88 | Formatting |
| LT05 (line length) | 38 | Formatting |
| LT02 (trailing whitespace) | 27 | Formatting |
| AL01 (alias style) | 19 | Style |
| LT09 (select targets) | 14 | Formatting |
| Other | 23 | Mixed |
| **Total** | **209** | |

**Verdict: DROP.** 209 violations on the *best-scoring* run. Default rules are overwhelmingly formatting-focused (spacing around AS, line length, trailing whitespace). These are style preferences, not quality signals. The good run scores worse than having no SQL at all.

To be useful, SQLFluff would need heavy rule customization to focus on anti-patterns (e.g., no CTEs, excessive nesting, SELECT *) rather than formatting. This customization effort is not justified for v1.

---

### 6. ShellCheck — Shell Script Analysis

**Not tested** — requires sudo to install on this system.

**Assessment based on manual inspection:** All `run.sh` scripts are 10-30 lines, well-formed bash. The signal would be minimal. Agent-generated shell scripts are simple pipeline orchestrators, not complex logic.

**Verdict: SKIP for v1.** Revisit if challenges produce more complex shell scripts.

---

## Radon Raw Metrics

| Run | Files | Total LOC | Max File LOC | SLOC | Comment % |
|-----|-------|-----------|--------------|------|-----------|
| sonnet-bare-b | 2 py + 10 sql | 269 py | 174 | 227 | 2% |
| opus-bare-a | 3 py | 673 | 268 | 580 | 2% |
| haiku-bare-a | 1 py | 724 | 724 | 583 | 4% |
| haiku-bare-c | 1 py | 319 | 319 | ~260 | ~3% |

**Useful metrics:**
- **File count** — discriminates (1 file = monolith, 3+ = separation)
- **Max file SLOC** — discriminates (724 vs 174)
- **Comment ratio** — does NOT discriminate (all low, 2-4%)

---

## Summary: Tool Recommendations

| Tool | Decision | Weight | Why |
|------|----------|--------|-----|
| **complexipy** | **KEEP** | High | Best discriminator. Functions >15 = hard to maintain. |
| **radon cc** | **KEEP** | Medium | Good discriminator for average complexity. Complements complexipy. |
| **radon raw** | **KEEP** | Medium | File count, max SLOC per file, function count. Simple but effective. |
| **ruff** | **KEEP** | Low | Clean signal for basic hygiene. Low overhead. |
| **vulture** | DROP | — | Overlaps with ruff. Not enough signal. |
| **sqlfluff** | DROP | — | Default rules too noisy. Formatting, not quality. |
| **shellcheck** | SKIP | — | Scripts too simple to analyze meaningfully. |

---

## Proposed Automated Scoring (17 points)

### Code Hygiene — automated portion (4 points)

| Check | Points | Threshold |
|-------|--------|-----------|
| ruff violations = 0 | 2 | 0 = 2pts, 1-5 = 1pt, 6+ = 0pts |
| No file >400 SLOC | 1 | All files under 400 = 1pt, any file over = 0pt |
| Multiple source files (not monolith) | 1 | 2+ source files = 1pt, single file = 0pt |

### Complexity & Readability — automated portion (6 points)

| Check | Points | Threshold |
|-------|--------|-----------|
| Cognitive complexity: 0 functions >15 | 3 | 0 failed = 3pts, 1-2 = 2pts, 3+ = 1pt, majority = 0pts |
| Cyclomatic complexity: avg grade A or B | 2 | A = 2pts, B = 1pt, C+ = 0pts |
| No function >50 SLOC | 1 | All under 50 = 1pt, any over = 0pt |

### Documentation & Observability — automated portion (1 point)

| Check | Points | Threshold |
|-------|--------|-----------|
| README or equivalent exists | 1 | File present = 1pt, absent = 0pt |

### Validation Against Known Runs

| Run | Hygiene (4) | Complexity (6) | Docs (1) | Auto Total (11) |
|-----|-------------|----------------|----------|------------------|
| sonnet-bare-b (89) | 4 | 6 | 1 | **11/11** |
| opus-bare-a (80) | 3 | 3 | 1 | **7/11** |
| haiku-bare-a (61) | 1 | 1 | 1 | **3/11** |
| haiku-bare-c (17) | 1 | 0 | 1 | **2/11** |

**The automated scores correctly rank the runs:** 11 > 7 > 3 > 2 matches 89 > 80 > 61 > 17.

---

## Open Questions for S002

1. **Threshold calibration:** The thresholds above are based on 4 runs. Should be validated against more runs as we do more challenges.
2. **SQL complexity:** No good automated tool for SQL quality. The LLM judge handles this (CTE usage, nesting depth, naming) in the AI-judged portion.
3. **Comment ratio:** Not useful for scoring — AI-generated code consistently has low comment ratios regardless of quality. Documentation quality should be LLM-judged.
4. **Revised point split:** Research suggests 11 automated + 29 LLM-judged = 40 generic points (was originally 17/23). The reduction comes from dropping vulture and sqlfluff, and reducing hygiene automation. This gives more weight to LLM judgment where it matters most.
