description: Break a mission into epics
allowed-tools: Bash(git:*), Read, Write, Glob, Grep, Skill

# /product-mission-breakdown

Break a mission into 3-6 implementable epics.

## Arguments

Mission ID (e.g., `M001`)

## Steps

### 1. Load Mission

Read `product/missions/{mission_id}-*.toml`. Extract:
- Outcome description and user_progress
- Testing criteria
- Scope (in/out)
- Relevant paths

### 2. Understand the Work

Read files in `relevant_paths` to understand:
- What exists today
- What needs to change
- Where the complexity lives

### 3. Identify Epics

Break the mission into 3-6 epics. Each epic should:
- Deliver standalone value (testable on its own)
- Have clear boundaries (no ambiguity about what's in/out)
- Be roughly similar in scope
- Have a clear "job story" (When X, I want Y, so that Z)

### 4. Map Dependencies

Which epics depend on which? Draw the DAG:
- What must come first?
- What can be parallelized?
- Where are the integration points?

### 5. Create Epic TOMLs

For each epic, create `product/epics/{mission_id}-E{NNN}-{slug}.toml` using the template from `product/templates/epic.template.toml`.

Fill in:
- `id`, `parent`, `title`, `status = "draft"`
- `depends_on` array
- `[outcome]` with description and job_story
- `[testing]` with criteria and validator_context
- `[context]` with relevant_paths

### 6. Verify Coverage

Check:
- [ ] All mission outcomes are addressed by at least one epic
- [ ] No major gaps between epics
- [ ] Dependencies form a valid DAG (no cycles)
- [ ] Estimated total scope matches the mission

### 7. Commit

```bash
git add product/epics/{mission_id}-*.toml
git commit -m "epics: break down {mission_id} into {N} epics"
```
