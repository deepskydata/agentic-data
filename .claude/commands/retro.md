description: Retrospective on an experiment — what worked, what to improve
allowed-tools: Read, Write, Edit, Glob, Grep, Bash(git log:*), Bash(git diff:*)

# /retro

You are running a retrospective on a completed experiment.

## Context

Read these files:
- `sessions/{challenge}/{date}/RESULTS.md`
- All findings: `sessions/{challenge}/{date}/FINDING-*.md`
- All score reports: `sessions/{challenge}/{date}/runs/*/SCORE.md`
- The scripts used: `scripts/`

## Steps

### 1. Review What Happened

Summarize:
- How many runs completed successfully vs. needed intervention
- Total wall time and cost
- Any infrastructure issues (rate limits, timeouts, hangs)

### 2. Assess the Framework

For each component, rate (working well / needs improvement / broken):

| Component | Status | Notes |
|-----------|--------|-------|
| Spec design (A/B/C gradient) | | |
| Worktree isolation | | |
| Run automation (`run-matrix.sh`) | | |
| Pre-checks | | |
| LLM judge evaluation | | |
| Results collection | | |
| Scoring rubric design | | |

### 3. Identify Improvements

Categories:
- **Framework:** changes to scripts, automation, evaluation process
- **Methodology:** changes to how we design specs, rubrics, or experiments
- **Content:** changes to how we present and publish results
- **Tooling:** new tools or integrations needed

For each improvement, note:
- What's the problem?
- What's the fix?
- How much effort?
- Priority (do now / next challenge / someday)

### 4. Capture Learnings

What did we learn that applies to future challenges?
- Spec design patterns that work
- Common failure modes to test for
- Scoring rubric design tips
- Content angles that resonate

### 5. Write the Retro

Save to `sessions/{challenge}/{date}/RETRO.md`:

```markdown
# Retrospective: {challenge} ({date})

## Summary
[2-3 sentences]

## What Worked
- [bullet points]

## What Didn't
- [bullet points]

## Improvements
| # | Category | Description | Effort | Priority |
|---|----------|-------------|--------|----------|
| 1 | | | | |

## Learnings for Future Challenges
- [bullet points]

## Next Challenge Ideas
- [based on what we learned]
```

### 6. Save to Memory

Use Huginn memory to persist key learnings:
```
remember(content="...", project="agentic-data", tags=["retro", "{challenge}"])
```
