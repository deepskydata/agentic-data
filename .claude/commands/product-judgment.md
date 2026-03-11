description: Validate story, epic, or mission completion against acceptance criteria
allowed-tools: Bash(git:*), Read, Write, Glob, Grep

# /product-judgment

Validate completion by checking acceptance criteria against what was actually built.

## Arguments

An artifact ID: story (M001-E001-S001), epic (M001-E001), or mission (M001).

## Steps

### 1. Identify Level

Determine what's being validated:
- **Story:** Check acceptance criteria directly
- **Epic:** First validate all child stories, then check epic criteria
- **Mission:** First validate all child epics, then check mission criteria

### 2. Story Validation

For each acceptance criterion:
1. Read the relevant files
2. Check if the criterion is met
3. Document pass/fail with evidence (file path + what you found)

All criteria must pass for the story to be complete.

### 3. Epic Validation

1. Validate all child stories first
2. If all stories pass, check the epic's testing criteria
3. Can the job story actually be fulfilled? Test it.

### 4. Mission Validation

1. Validate all child epics first
2. If all epics pass, check the mission's testing criteria
3. Has the user_progress been achieved? (from state A to state B)

### 5. Update Status

If validation passes:
```toml
status = "complete"
```

If validation fails, document what's missing and keep status as-is.

### 6. Cascade

After validating a story:
- Check if its parent epic is now complete (all stories done?)
- If so, check if the parent mission is now complete (all epics done?)

Report the cascade result.

### 7. Commit

```bash
git add product/
git commit -m "validate: {artifact_id} - {pass/fail}"
```
