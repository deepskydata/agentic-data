description: Scaffold a new challenge with specs, rubric, and seed directory
allowed-tools: Read, Write, Edit, Glob, Grep, Bash(mkdir:*), Bash(git:*)

# /new-challenge

You are scaffolding a new challenge for the agentic coding comparison framework.

## Context

Read these files for reference:
- `README.md` — project overview and challenge format
- `HOW_WE_WORK.md` — the experiment workflow
- `challenges/github-analytics/` — reference challenge (read all files for patterns)

## Steps

### 1. Understand the Challenge

Ask the user:
- What is the data engineering task?
- What's the key intellectual test? (The thing that separates good from great — like cohort-based metrics in github-analytics)
- What external dependencies are needed? (APIs, tokens, datasets)
- Approximate scope — should a capable agent finish in 10-30 minutes?

### 2. Create Directory Structure

```
challenges/{challenge-name}/
├── SPEC-A.md
├── SPEC-B.md
├── SPEC-C.md
├── EVALUATION.md          # 60pts challenge-specific only
├── PROMPTS.md
├── pre-check.sh           # Challenge-specific automated checks
└── seed/
    ├── pyproject.toml
    ├── .env.example
    ├── .gitignore
    └── README.md
```

### 3. Write the Three Specs

Follow the spec gradient:

**SPEC-A.md (tool-agnostic):**
- Describe only desired outcomes
- Name the data sources and target metrics
- Do NOT name tools, file structures, or column names
- Let the agent choose everything

**SPEC-B.md (principled):**
- Everything in A, plus:
- Architectural requirements (separation of concerns, testing, data quality)
- Data modeling principles (but not specific patterns)
- Do NOT name specific tools

**SPEC-C.md (prescriptive):**
- Everything in B, plus:
- Name exact tools (e.g., dlt, dbt, DuckDB)
- Specify file structure, column names, tests
- Include exact schema definitions

### 4. Write the Evaluation Rubric

`EVALUATION.md` — **60 points** challenge-specific only. Use `evaluation/CHALLENGE-TEMPLATE.md` as the template.

The generic 40 points (code hygiene, complexity, resilience, structure, documentation) are inherited automatically from `evaluation/GENERIC.md` — do NOT duplicate them.

1. **Domain Design (20):** Data model quality specific to this challenge
2. **Domain Logic (30):** Correctness of the core intellectual test — break into 2-6 sub-metrics
3. **Domain Practices (10):** Domain-specific engineering concerns (API handling, idempotency, etc.)

Include detailed sub-criteria for domain logic (the main discriminator). The hardest sub-metric should test something non-obvious.

Also create `pre-check.sh` — a shell script that runs challenge-specific automated checks (e.g., database inspection, pattern matching). Use `challenges/github-analytics/pre-check.sh` as a reference.

**Important:** Design the rubric BEFORE any runs happen. No moving goalposts.

### 5. Write PROMPTS.md

Document the exact prompt that will be used for all 9 runs. Default:

```
Read SPEC.md and build the complete solution. Run it to verify it works.
```

### 6. Create Seed Files

Minimal starter files that every run gets:
- `pyproject.toml` with project name and Python version
- `.env.example` with required environment variables
- `.gitignore` appropriate for the stack
- `README.md` with one-line description

### 7. Commit

```bash
git add challenges/{challenge-name}/
git commit -m "challenge: add {challenge-name}"
```

## Quality Checks

Before committing, verify:
- [ ] SPEC-A contains NO tool names or file structure
- [ ] SPEC-B contains NO tool names (only principles)
- [ ] SPEC-C is specific enough that a contractor could follow it
- [ ] EVALUATION.md has 60pts across 3 dimensions (Design 20 + Logic 30 + Practices 10)
- [ ] EVALUATION.md does NOT duplicate generic criteria (no lint, naming, modularity, error handling)
- [ ] The key intellectual test is clearly defined in Domain Logic
- [ ] pre-check.sh runs automated checks specific to this challenge
- [ ] Seed files are minimal — no hints about implementation
- [ ] PROMPTS.md documents the exact prompt
