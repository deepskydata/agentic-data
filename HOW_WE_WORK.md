# How We Work

This project uses a structured experiment workflow and product planning process powered by Claude Code. This document is the single source of truth for how ideas become challenges and how challenges become published results.

For technical conventions and project structure, see [CLAUDE.md](./CLAUDE.md).

---

## Two Workflows

This project has two interconnected workflows:

1. **Product planning** — deciding *what* to build (new challenges, framework features, improvements)
2. **Experiment execution** — running challenges through the 3×3 matrix and producing results

```
Missions ──► Epics ──► Stories ──► Implementation
                                        │
                          ┌─────────────┘
                          ▼
Design ──► Setup ──► Run ──► Evaluate ──► Analyze ──► Content
```

---

## Product Planning

### The Hierarchy

```
product/missions/   "What do we need to prove?"
    ↓
product/epics/      "What chunks of work deliver this?"
    ↓
product/stories/    "What specific things do we build?"
```

Each level feeds the next. Validation flows back up — a completed story validates its epic, a completed epic validates its mission.

### Levels

#### Missions (product/missions/*.toml)
Outcome-oriented work packages. Each mission proves something about the project.
- **Command:** `/plan-mission`
- **Naming:** `M001-short-description.toml`

#### Epics (product/epics/*.toml)
Breakdown of missions into implementable chunks. Each epic delivers a working, testable piece.
- **Command:** `/product-mission-breakdown`
- **Naming:** `M001-E001-short-description.toml`

#### Stories (product/stories/*.toml)
Concrete, implementable work items with acceptance criteria. Small enough to complete in one session.
- **Command:** `/product-epic-breakdown`
- **Naming:** `M001-E001-S001-short-description.toml`

### Validation

`/product-judgment` validates completion up the hierarchy:
```
story complete? ──► epic complete? ──► mission complete?
```

### The Planning Flow

1. **Planning:** `/plan-mission` → mission TOML → `/product-mission-breakdown` → `/product-epic-breakdown`
2. **Implementation:** Pick stories, implement them
3. **Validation:** `/product-judgment` → validates story → epic → mission
4. **Learning:** `/retro` → feeds next cycle

---

## Experiment Execution

### The Lifecycle

```
Design ──► Setup ──► Run ──► Evaluate ──► Analyze ──► Content
```

Each challenge moves through these stages. A challenge is complete when results are written up and content is published.

---

## Stages

### 1. Design

Create the challenge definition. This is the intellectual core — the specs and rubric determine what we learn.

| Artifact | Purpose | Who Sees It |
|----------|---------|-------------|
| `SPEC-A.md` | Tool-agnostic brief | Agent |
| `SPEC-B.md` | Principled brief | Agent |
| `SPEC-C.md` | Prescriptive brief | Agent |
| `EVALUATION.md` | Scoring rubric | Human + LLM judge only |
| `PROMPTS.md` | Exact prompt used | Documentation |
| `seed/` | Minimal starter files | Agent |

**Command:** `/new-challenge`

**Key principle:** The rubric is designed *before* any runs happen. No moving goalposts.

### 2. Setup

```bash
./scripts/setup-worktrees.sh {challenge}
```

Creates 9 isolated git worktrees:
```
runs/{challenge}/
├── seed/          ← base git repo
├── haiku-a/       ← Haiku + Spec A
├── haiku-b/       ← Haiku + Spec B
├── haiku-c/       ← Haiku + Spec C
├── sonnet-a/      ← Sonnet + Spec A
├── ...
└── opus-c/        ← Opus + Spec C
```

### 3. Run

```bash
./scripts/run-matrix.sh {challenge}          # All 9
./scripts/run-single.sh {challenge} {m} {s}  # One cell
```

Every run:
- Uses the exact same prompt (from PROMPTS.md)
- Runs in `claude -p` (non-interactive) mode
- Has a $5.00 budget cap
- No CLAUDE.md, no MCP, no follow-up coaching
- Captures conversation log, token usage, and git diff

### 4. Evaluate

```bash
./scripts/evaluate-matrix.sh {challenge}
```

Two-phase evaluation:
1. **Pre-checks** — automated mechanical tests (does run.sh work? tables exist? pattern detection)
2. **LLM judge** — Opus scores against the rubric with pre-check facts as input

**Command:** `/score-run` for manual scoring

### 5. Analyze

Read all scoring reports. Look for patterns across the matrix.

**Command:** `/write-findings` — synthesize into FINDING-*.md documents

Questions to answer:
- Which dimension matters more: model or spec?
- Does a principled spec + cheap model beat an expensive model + agnostic spec?
- Where does each model fail — same failure modes or different?
- What's the cheapest run scoring ≥ 80?

### 6. Content

Transform findings into content for YouTube, LinkedIn, and newsletter.

**Command:** `/plan-content`

---

## The Matrix

Each challenge runs 3 models against 3 spec variants:

|  | Spec A (agnostic) | Spec B (principled) | Spec C (prescriptive) |
|---|---|---|---|
| **Haiku** | outcomes only | + architecture | + exact tools & schema |
| **Sonnet** | outcomes only | + architecture | + exact tools & schema |
| **Opus** | outcomes only | + architecture | + exact tools & schema |

---

## Experiment Variants (B2, etc.)

After the initial 3×3 matrix, we sometimes run targeted experiments to test hypotheses. These get their own spec variant (e.g., SPEC-B2.md) and a single model run.

Variant experiments:
- Have a clear hypothesis documented before the run
- Use the same evaluation rubric as the main matrix
- Get their own FINDING-*.md writeup
- Are named `{model}-{spec}` (e.g., `sonnet-b2`)

---

## Results Structure

```
sessions/{challenge}/{date}/
├── RESULTS.md              Summary with scoring matrix
├── FINDING-*.md            Individual experiment findings
├── logs/                   Raw conversation logs and metadata
│   ├── {model}-{spec}.stream.jsonl
│   └── {model}-{spec}.meta.json
├── pre-checks/             Automated pre-check YAML
└── runs/
    ├── haiku-a/SCORE.md    Per-run scoring report
    ├── sonnet-b/SCORE.md
    └── ...
```

---

## Slash Commands Reference

### Product Layer

| Command | Creates | From |
|---------|---------|------|
| `/plan-mission` | Mission TOML | User's goal or idea |
| `/product-mission-breakdown` | Epic TOMLs | Mission TOML |
| `/product-epic-breakdown` | Story TOMLs | Epic TOML |
| `/product-judgment` | Validation result | Completed work |

### Experiment Workflow

| Command | Creates | From |
|---------|---------|------|
| `/new-challenge` | Challenge directory with specs, rubric, seed | User's challenge idea |
| `/score-run` | Structured scoring report | Rubric + run output |
| `/write-findings` | FINDING-*.md document | Pattern across multiple runs |
| `/plan-content` | Content plan (video/blog/newsletter) | Experiment results |
| `/retro` | Retrospective notes + improvement tasks | Completed experiment |

---

## Key Files

| File | Purpose |
|------|---------|
| `CLAUDE.md` | Technical conventions, project structure, configuration |
| `HOW_WE_WORK.md` | This document — workflows and processes |
| `README.md` | Public-facing project description |
| `product/missions/` | Mission TOML files |
| `product/epics/` | Epic TOML files |
| `product/stories/` | Story TOML files |
| `challenges/` | Challenge definitions |
| `scripts/` | Automation scripts |
| `sessions/` | Results and findings |
