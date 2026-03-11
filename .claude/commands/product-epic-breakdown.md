description: Break an epic into implementable stories
allowed-tools: Bash(git:*), Read, Write, Glob, Grep, Skill

# /product-epic-breakdown

Break an epic into implementable stories with acceptance criteria.

## Arguments

Epic ID (e.g., `M001-E001`)

## Steps

### 1. Load Context

Read:
- `product/epics/{epic_id}-*.toml` — the epic
- Its parent mission: `product/missions/{mission_id}-*.toml`
- Files in the epic's `relevant_paths`

### 2. Identify Stories

Break the epic into stories. Each story should:
- Be completable in one session
- Have a single, clear purpose
- Be testable in isolation
- Result in working, shippable changes

**Sizing guide:**
- Too big → split into multiple stories
- Just right → one function/script/config change
- Too small → combine with another story

### 3. Map Dependencies

Which stories depend on which?
- What must come first?
- What can be parallelized?

### 4. Write Acceptance Criteria

For each story, write specific, testable acceptance criteria:

```toml
[[acceptance_criteria.criteria]]
test = "unit"           # or "integration", "e2e", "manual"
description = "Specific testable behavior"
```

Every criterion should be verifiable without subjective judgment.

### 5. Create Story TOMLs

For each story, create `product/stories/{epic_id}-S{NNN}-{slug}.toml` using the template from `product/templates/story.template.toml`.

### 6. Verify Coverage

Check:
- [ ] All epic outcomes are addressed
- [ ] Acceptance criteria are specific and testable
- [ ] Dependencies form a valid DAG
- [ ] Stories are appropriately sized (one session each)

### 7. Commit

```bash
git add product/stories/{epic_id}-*.toml
git commit -m "stories: break down {epic_id} into {N} stories"
```
