description: Analyze experiment results and write a FINDING document
allowed-tools: Read, Write, Edit, Glob, Grep

# /write-findings

You are analyzing experiment results and writing a finding document.

## Context

Read these files first:
- `sessions/{challenge}/{date}/RESULTS.md` — the summary matrix
- All score reports in `sessions/{challenge}/{date}/runs/*/SCORE.md`
- The evaluation rubric: `challenges/{challenge}/EVALUATION.md`
- Any existing findings: `sessions/{challenge}/{date}/FINDING-*.md`

## Steps

### 1. Identify the Pattern

Ask the user what pattern or hypothesis they want to explore. Examples:
- "Why did Haiku get worse with more guidance?"
- "One sentence beat two hours of specification"
- "All models converge on the same tool choices"
- "The cohort test perfectly separates model tiers"

If the user doesn't have a specific hypothesis, scan the scoring matrix for:
- Surprising inversions (score goes down when expected to go up)
- Large gaps between adjacent cells
- Perfect correlations across a row or column
- Outlier scores that break the pattern

### 2. Gather Evidence

For the chosen finding, collect:
- Exact scores from the relevant runs
- Specific code examples (with file paths) showing what each run did
- The scoring rationale from SCORE.md files
- Comparison data (what changed between the runs)

### 3. Write the Finding

Create `sessions/{challenge}/{date}/FINDING-{slug}.md`:

```markdown
# Finding: {One-Line Title}

**Experiment date:** {date}
**Run:** {relevant run(s)}

## Setup

[What was the experimental condition? What were we comparing?]

## The Intervention

[If this is about a variant experiment (B2, etc.), what changed?]

## Result

[Table comparing the relevant runs — scores, key differences]

## What the Model Did

[Specific details of what the model produced — with code examples if relevant]

## Why This Matters

[Connect the finding to the broader question: does the spec matter? when does a better model stop helping?]

## The Takeaway

[One paragraph — the actionable insight for someone using AI coding agents]

## Full Scoring Comparison

[Detailed breakdown table across all rubric categories]

## Files

[Links to specs, worktrees, metadata, logs]
```

### 4. Review

Before finishing, verify:
- [ ] The finding is supported by specific evidence (scores, code, behavior)
- [ ] The comparison is fair (same rubric, same conditions except the variable)
- [ ] The takeaway is actionable — someone can use this insight
- [ ] The writing is clear enough for a non-technical reader to follow the argument

## Writing Style

- Lead with the punchline, then explain
- Use tables for comparisons
- Include specific numbers, not just "better" or "worse"
- Keep it under 2 pages
- Reference the FINDING-B2.md in github-analytics as the gold standard for format
