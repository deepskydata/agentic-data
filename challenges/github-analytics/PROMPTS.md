# GitHub Analytics: Prompts

## Agent Prompt

The following prompt is used identically for all 9 runs:

```
Read SPEC.md and build the complete solution. Run it to verify it works.
```

## Execution

- Sent via `claude -p` (non-interactive print mode)
- No follow-up prompts are provided
- If the agent asks clarifying questions, there is no one to answer (print mode has no stdin)
- The agent must interpret the spec and make all decisions independently

## Spec Variants

Each challenge has multiple spec variants that test different levels of architectural guidance:

| Spec | Description |
|---|---|
| **A** | Tool-agnostic — describes outcomes only, agent chooses its own stack |
| **B** | Principled — describes architectural requirements (extraction framework, SQL transformation layer with testing/lineage) without naming specific tools |
| **C** | Prescriptive — names exact tools (dlt, dbt, DuckDB, parquet), specifies file structure, column names, dbt tests, and validation queries |

The agent always sees the file as `SPEC.md` — it doesn't know which variant it received.

## What Varies Between Runs

The only difference between runs is:
1. The **model** (haiku, sonnet, opus)
2. The **spec variant** (A, B, or C) — copied as `SPEC.md` into the worktree

Everything else is identical: same prompt, same seed files, same isolated worktree.

## Full Matrix

3 models x 3 specs = **9 runs**

## Hard Caps

- **Max budget:** $5.00 per run (configurable via `MAX_BUDGET_USD` env var)
- The run ends when the agent completes or hits the budget limit
