description: Write a shareable lab report summarizing an experiment session
allowed-tools: Read, Write, Edit, Glob, Grep

# /lab-report

Write a concise, shareable lab report summarizing the results of an experiment session.

## Arguments

Optional: `{challenge} {date}` — defaults to the most recent session.

## Context

Read these files first:
- All score reports: `sessions/{challenge}/{date}/runs/*/SCORE.md`
- All findings: `sessions/{challenge}/{date}/FINDING-*.md`
- The specs used: `challenges/{challenge}/SPEC-*.md`
- The principles library (if it exists): `specs/README.md`, `specs/principles/*.md`
- The challenge rubric: `challenges/{challenge}/EVALUATION.md`
- The generic rubric: `evaluation/GENERIC.md`

If no `{challenge}/{date}` is given, find the most recent session:
```
ls -t sessions/*/
```

## Steps

### 1. Understand the Experiment

Scan the score reports and findings to answer:
- What was the question being tested?
- What changed between runs (model, spec variant, principles)?
- What were the scores?

Ask the user if the question or framing isn't clear from the files alone.

### 2. Write the Lab Report

Create `sessions/{challenge}/{date}/LAB-REPORT.md` using this structure:

```markdown
# Lab Report: {Title — the key insight, not the method}

**Date:** {date}

**Model:** {model(s) tested}
**Task:** {challenge} — {one-sentence description of what the agent builds}

---

## Question

{One sentence: what were we trying to find out?}

## Method

{2-3 sentences: how the framework works, what was held constant, what varied.
Include scoring approach (100-point rubric, generic + challenge layers).
Include budget cap.}

## Results

{Summary table: runs, what changed, scores, deltas}

### What worked

{Table or list of interventions that improved scores, with exact wording if applicable and observed effect}

### What didn't work

{Table or list of interventions that hurt or had no effect, with explanation of why}

## Key Findings

{3-5 numbered findings, each with a bolded one-line summary and 2-3 sentences of explanation.
Focus on insights that generalize beyond this specific experiment.}

## Score Breakdown: Best Run ({run name}, {score}/100)

{ASCII score breakdown showing both layers with automated vs AI-judged attribution}

## Conclusion

{One paragraph: the actionable takeaway. What should someone do differently based on this?}

---

*Part of the [Agentic Data](https://github.com/timovetter/agentic-data) project — a reproducible framework for comparing AI coding agents on real data engineering tasks.*
```

### 3. Writing Guidelines

- **Lead with the insight, not the method.** The title should be the finding, not "Experiment B5 Results."
- **Include exact numbers.** Scores, deltas, point breakdowns — not "better" or "worse."
- **Show exact wording of principles/interventions.** The reader should be able to reproduce what you did.
- **Keep it under 2 pages.** This is a summary, not the full finding. Link to FINDING-*.md for deep dives.
- **No internal jargon.** Someone unfamiliar with the project should understand the report.
- **No researcher/author line.** The date and project link are sufficient attribution.
- **Tables over prose** for comparisons. Prose for explanations.

### 4. Review Checklist

Before finishing, verify:
- [ ] The title captures the key insight (not just "experiment results")
- [ ] The question is falsifiable — it could have gone either way
- [ ] Results table shows clear before/after with deltas
- [ ] Every claim has a specific score or observation backing it
- [ ] The conclusion is actionable — someone can use this
- [ ] Readable by someone who has never seen the project before
- [ ] Under 2 pages / ~120 lines
