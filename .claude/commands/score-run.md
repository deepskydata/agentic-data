description: Score a completed run using the evaluation rubric
allowed-tools: Read, Write, Edit, Glob, Grep, Bash(ls:*), Bash(cat:*), Bash(git diff:*), Bash(git log:*)

# /score-run

You are scoring a completed experiment run against the two-layer evaluation framework.

## Arguments

The user should provide: `{challenge} {model} {spec}` (e.g., `github-analytics sonnet b`)

## Steps

### 1. Load Context

Read these files:
- `evaluation/GENERIC.md` — the generic rubric (40pts, 5 dimensions)
- `challenges/{challenge}/EVALUATION.md` — the challenge-specific rubric (60pts, 3 dimensions)
- The run's worktree: `runs/{challenge}/{model}-{spec}/` — read the key files the agent created
- Pre-check results if available: `sessions/{challenge}/*/pre-checks/{model}-{spec}.yaml`
- The conversation log if available: `sessions/{challenge}/*/logs/{model}-{spec}.stream.jsonl`

### 2. Note Automated Scores

From the pre-check YAML, extract the automated scores:
- `hygiene_auto` (0-4), `complexity_auto` (0-6), `docs_auto` (0-1)
- `auto_total` (0-11)

These are **fixed** — use them exactly as-is in the score report.

### 3. Examine the Run

In the worktree (`runs/{challenge}/{model}-{spec}/`):
- Read `run.sh` and try to understand what the pipeline does
- Read the main transformation logic (SQL files, Python scripts, dbt models)
- Check for tests, validation, and data quality checks
- Look at the data model design (schema, grain, date handling)
- Run `git diff` against the seed to see everything the agent created

### 4. Score Against Both Rubrics

Score the generic layer (40pts) and challenge layer (60pts) separately.

For generic dimensions with automated sub-scores, use the pre-check values directly.
For AI-judged sub-scores, assess and provide evidence.

### 5. Write the Score Report

Create `sessions/{challenge}/{date}/runs/{model}-{spec}/SCORE.md`:

```markdown
# {challenge}: {model}-{spec} Score Report

**Date:** {date}
**Model:** {model}
**Spec:** {spec}

## Generic Layer (40pts)

### 1. Code Hygiene (/10)
- Automated: X/4  [ruff=X/2, max_sloc=X/1, file_count=X/1]
- AI-judged: X/6  [naming=X/2, no_copypaste=X/2, clean_imports=X/2]
**Score: X/10**
[evidence]

### 2. Complexity & Readability (/10)
- Automated: X/6  [cognitive=X/3, cyclomatic=X/2, func_length=X/1]
- AI-judged: X/4  [naming=X/2, organization=X/2]
**Score: X/10**
[evidence]

### 3. Error Handling & Resilience (/8)
- AI-judged: X/8
**Score: X/8**

### 4. Structure & Modularity (/8)
- AI-judged: X/8
**Score: X/8**

### 5. Documentation & Observability (/4)
- Automated: X/1
- AI-judged: X/3
**Score: X/4**

**Generic subtotal: X/40**

## Challenge Layer (60pts)

### 6. Domain Design (/20)
**Score: X/20**

### 7. Domain Logic (/30)
[sub-metrics from challenge rubric]
**Score: X/30**

### 8. Domain Practices (/10)
**Score: X/10**

**Challenge subtotal: X/60**

## TOTAL: X/100

## Observations
- [3-5 bullet points]

## Tool Choices
- [what the agent chose and why]
```

### 6. Cross-Reference

If other runs have been scored, briefly note how this run compares.

## Scoring Principles

- **Automated scores are fixed** — use pre-check values, don't re-derive
- Score against the rubric, not against other runs
- Be specific — cite file paths and line numbers
- Partial credit is fine — explain what's right and what's wrong
- The rubric was designed before the runs — respect it
