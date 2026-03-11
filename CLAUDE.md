# CLAUDE.md - Agentic Data

Best practices and conventions for working on this project.

---

## Overview

A reproducible framework for comparing how AI coding agents perform on real data engineering tasks — across different models and specification styles.

**3 models × 3 specs = 9 runs per challenge.**

---

## Project Structure

```
evaluation/                 Generic scoring layer
  GENERIC.md                Generic rubric (40pts, 5 dimensions)
  CHALLENGE-TEMPLATE.md     Template for challenge-specific rubrics

challenges/{name}/          Challenge definitions
  SPEC-A.md                 Tool-agnostic — outcomes only
  SPEC-B.md                 Principled — architecture without tools
  SPEC-C.md                 Prescriptive — exact tools, schema, tests
  EVALUATION.md             Challenge-specific rubric (60pts, never shown to agent)
  PROMPTS.md                Exact prompt used
  pre-check.sh              Challenge-specific automated checks
  seed/                     Minimal starter files

scripts/                    Automation
  setup-worktrees.sh        Create 9 isolated worktrees
  run-single.sh             Run one cell
  run-matrix.sh             Run all 9 sequentially
  pre-check.sh              Orchestrator: generic + challenge pre-checks
  pre-check-generic.sh      Generic automated checks (11pts scored)
  evaluate-run.sh           Pre-check + LLM judge for one run
  evaluate-matrix.sh        Evaluate all 9
  collect-results.sh        Build summary matrix

sessions/{challenge}/{date}/ Results
  RESULTS.md                Summary writeup
  FINDING-*.md              Experiment findings
  logs/                     Conversation logs, diffs, metadata
  pre-checks/               Automated pre-check YAML (generic + challenge + merged)
  runs/{model}-{spec}/      Per-run scoring reports

product/                    Product planning
  missions/                 Outcome-oriented work packages (TOML)
  epics/                    Chunks of work within a mission (TOML)
  stories/                  Specific implementable units (TOML)
  templates/                TOML templates for each level

runs/                       Generated worktrees (gitignored)
```

---

## The Experiment Workflow

```
Design challenge → Setup worktrees → Run matrix → Evaluate → Analyze → Content
```

### 1. Design a Challenge

Create `challenges/{name}/` with SPEC-A/B/C.md, EVALUATION.md, PROMPTS.md, and seed/.

- **Command:** `/new-challenge`

### 2. Setup Worktrees

```bash
./scripts/setup-worktrees.sh {challenge}
```

Creates 9 isolated git worktrees under `runs/{challenge}/`, each branched from the same seed commit with its spec variant.

### 3. Run the Matrix

```bash
# All 9 sequentially
./scripts/run-matrix.sh {challenge}

# Single cell
./scripts/run-single.sh {challenge} {model} {spec}

# Filter
./scripts/run-matrix.sh {challenge} --model sonnet
./scripts/run-matrix.sh {challenge} --spec a
```

Each run uses `claude -p` (non-interactive), $5.00 budget cap, no CLAUDE.md, no MCP.

### 4. Evaluate

```bash
# All runs
./scripts/evaluate-matrix.sh {challenge}

# Single run
./scripts/evaluate-run.sh {challenge} {model} {spec}
```

### 5. Analyze & Write

```bash
./scripts/collect-results.sh {challenge}
```

- **Command:** `/write-findings` — synthesize results into findings
- **Command:** `/plan-content` — plan video/blog/newsletter

---

## Models

| Model | CLI Flag | Use Case |
|-------|----------|----------|
| **Haiku** | `--model haiku` | Fast, cheap, lightweight |
| **Sonnet** | `--model sonnet` | Balanced workhorse |
| **Opus** | `--model opus` | Most capable, expensive |

## Spec Gradient

| Spec | Style | What the Agent Sees |
|------|-------|---------------------|
| **A** | Tool-agnostic | Desired outcomes only |
| **B** | Principled | + Architectural requirements, no tool names |
| **C** | Prescriptive | + Exact tools, file structure, column names, tests |

The agent always sees its spec as `SPEC.md` — it doesn't know which variant it received.

---

## Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `GITHUB_TOKEN` | — | GitHub API token (for github-analytics) |
| `MAX_BUDGET_USD` | `5.00` | Max dollar spend per run |
| `JUDGE_MODEL` | `opus` | Model used for LLM judging |
| `SESSION_DIR` | `sessions/{challenge}/{date}` | Override session output directory |

---

## Commands

### Experiment Workflow

| Command | Description |
|---------|-------------|
| `/new-challenge` | Scaffold a new challenge with specs, rubric, and seed |
| `/score-run` | Score a completed run using the evaluation rubric |
| `/write-findings` | Analyze results and write a FINDING-*.md document |
| `/lab-report` | Write a shareable lab report summarizing an experiment session |
| `/plan-content` | Plan video/blog/newsletter content from experiment results |
| `/retro` | Retrospective on the experiment — what worked, what to improve |

### Product Layer

| Command | Description |
|---------|-------------|
| `/plan-mission` | Plan a mission with codebase exploration |
| `/product-mission-breakdown` | Break a mission into 3-6 epics |
| `/product-epic-breakdown` | Break an epic into implementable stories |
| `/product-judgment` | Validate story/epic/mission completion |

---

## Critical Rules

**Reproducibility is everything**
- Same prompt for all 9 runs, no hints, no corrections
- Each run starts from identical state (seed commit + spec variant)
- Budget cap is hard — no exceptions

**Two-layer evaluation**
- Generic layer (40pts): code hygiene, complexity, resilience, structure, docs — same for all challenges
- Challenge layer (60pts): domain design, domain logic, domain practices — per challenge
- Automated pre-check scores (11pts) are fixed — the LLM judge cannot override them
- Always run pre-checks before LLM judge
- Score against the rubric, not against other runs
- Human review is final — LLM judge is a first pass

**Never show the agent the rubric**
- EVALUATION.md and GENERIC.md are internal only
- The agent sees only SPEC.md

---

## Huginn Memory (Project-Scoped)

This project is registered in Huginn Memory as `project="agentic-data"`.

When using MCP tools (`mcp__huginn-memory__*`), **always pass `project="agentic-data"`** on these scoped tools:
- **Memory:** remember, recall, decide, forget, summarize
- **Tasks:** create_task, update_task, list_tasks, get_task, dismiss_task, surface_daily_candidates
- **Agents:** get_agent_profile, update_agent_profile, log_agent_execution, get_agent_metrics, log_feedback, get_feedback_summary, get_content_calendar, update_content_calendar

Global tools (daily entries, cashflow, time tracking, brainstorm, web distillation) do **not** take a project parameter.
