description: Plan a mission with exploration and structured TOML creation
allowed-tools: Bash(git:*), Read, Write, Glob, Grep, Agent

# /plan-mission

Plan a mission — an outcome-oriented work package that advances the project.

## Arguments

Optional: a description of what the user wants to achieve.

## Steps

### 1. Understand Intent

Ask the user:
- What do you want to achieve? (new challenge, framework improvement, content series?)
- Why now? What triggered this?
- What does success look like?
- What's explicitly out of scope?

### 2. Explore the Codebase

Use agents to explore in parallel:
- **Current state:** What exists today that's relevant?
- **Blast radius:** What would this mission touch?
- **Dependencies:** What needs to exist first?
- **Patterns:** How was similar work done before?

### 3. Scope Decision

Present 2-3 scope options to the user:
- **Option A:** Minimal — the smallest thing that delivers value
- **Option B:** Balanced — the natural scope
- **Option C:** Ambitious — the full vision

Let the user choose before committing to a scope.

### 4. Create Mission TOML

Find the next available mission number (MXXX) and create:

`product/missions/M{NNN}-{slug}.toml`

Use the template from `product/templates/mission.template.toml`. Fill in:
- `id`, `title`, `status = "draft"`
- `[outcome]` with description and user_progress
- `[testing]` with observable criteria
- `[scope]` with in_scope, out_of_scope
- `[context]` with relevant_paths
- `[notes]` with considerations from exploration

### 5. Next Steps

Ask the user:
- Run `/product-mission-breakdown` now to break into epics?
- Or commit as draft and come back later?

### 6. Commit

```bash
git add product/missions/M{NNN}-*.toml
git commit -m "mission: add M{NNN} - {title}"
```

## Anti-Patterns

- **Skipping exploration:** Don't define scope without understanding what exists
- **Boiling the ocean:** A mission should be completable in 1-2 weeks of focused work
- **Vague criteria:** "Improve X" is not a criterion. "X does Y when Z" is.
- **Missing non-goals:** Explicitly state what's out of scope
