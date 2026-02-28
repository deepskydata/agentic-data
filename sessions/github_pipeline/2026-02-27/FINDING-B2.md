# Finding: One Sentence Beat Two Hours of Specification

**Experiment date:** 2026-02-27
**Run:** sonnet-bare-b2 (35m 33s)

## Setup

After completing the 3x3 matrix, we noticed that the main scoring gap between Spec B (principled) and Spec C (prescriptive) was the **date spine** — a data modeling pattern where every calendar day gets a row, even when nothing happened. Spec C explicitly named `generate_series` and specified 366 rows per repo. Spec B didn't mention it, and both Sonnet and Opus missed it.

We hypothesized that the models didn't fail because they *couldn't* build a date spine — they failed because they didn't *think they needed one*. Their mental model was: aggregate events by date, UNION all event dates, COALESCE to zero. That feels complete. The gap is invisible unless you're thinking about the consumer of the data.

## The Intervention

We created SPEC-B2.md — identical to SPEC-B.md with one sentence added:

> **Null means unknown. Zero means nothing happened. Your output must never confuse the two.**

No tool names. No mention of `generate_series` or date spines. Just a data modeling principle.

## Result

| Run | Score | Data Model | Date Spine? | Spec Effort |
|---|---|---|---|---|
| sonnet-b | 89 | 15/20 | No (UNION of activity dates) | ~30 min |
| **sonnet-b2** | **92** | **20/20** | **Yes** (`range(0,400)` x repos) | ~30 min + 1 sentence |
| sonnet-c | 91 | 20/20 | Yes (per spec) | ~2 hours |

One sentence of principle scored higher than two hours of prescription.

## What the Model Did

The agent read the principle and:

1. Built a `date_spine` CTE using `range(0, 400)` cross-joined with all repos
2. Left-joined every event table to the spine
3. COALESCE'd all metrics to 0 (not null)
4. Added a validation query that explicitly checks `WHERE commits IS NULL` (returns 0 rows)
5. Commented throughout the code: *"Zero means nothing happened that day. Days with no data show zeros, not nulls."*

It connected an abstract principle to a concrete implementation pattern — without being told which pattern to use.

## Why B2 > C

Sonnet-B2 (92) edged out Sonnet-C (91) because:

- **Same date spine quality** — both produce a proper dense time series
- **Better engineering** — B2 chose its own tools and wired them correctly. C was told to use dlt but quietly used `requests + pyarrow` instead, losing an engineering point for not following its own spec
- **Principled specs produce principled code** — the B2 codebase has comments explaining *why* things are done, not just *what* is done

## The Takeaway

The gap between a good spec and a great spec isn't length — it's whether you encode the *principles* that separate a senior engineer from a mid-level one.

A senior knows you need a date spine not because someone told them to use `generate_series`, but because they understand that zero and absent are different things. When you write that understanding into the spec, the model discovers the pattern on its own.

**The art isn't writing longer specs. It's writing the right sentences.**

## Full Scoring Comparison

| Criterion | B (89) | B2 (92) | C (91) |
|---|---|---|---|
| End-to-end /25 | 25 | 25 | 22 |
| Data model /20 | 15 | **20** | 20 |
| Metrics /30 | 27 | 25 | 28 |
| Engineering /10 | 8 | 8 | 7 |
| Code quality /15 | 14 | 14 | 14 |

## Files

- Spec used: `challenges/001-github-analytics/SPEC-B2.md`
- Worktree: `runs/001/sonnet-bare-b2/`
- Metadata: `sessions/github_pipeline/2026-02-27/logs/sonnet-bare-b2.meta.json`
- Stream log: `sessions/github_pipeline/2026-02-27/logs/sonnet-bare-b2.stream.jsonl`
