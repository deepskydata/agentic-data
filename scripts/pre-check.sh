#!/usr/bin/env bash
set -euo pipefail

# Orchestrator: runs generic + challenge-specific pre-checks on a completed run.
# Produces 3 YAML files:
#   {run}.generic.yaml   — generic automated checks and scores
#   {run}.challenge.yaml — challenge-specific checks (if script exists)
#   {run}.yaml           — merged result with run metadata
#
# Usage: ./scripts/pre-check.sh <challenge> <model> <spec>
# Example: ./scripts/pre-check.sh github-analytics sonnet b

CHALLENGE="${1:?Usage: pre-check.sh <challenge> <model> <spec>}"
MODEL="${2:?}"
SPEC="${3:?}"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
RUN_LABEL="${MODEL}-${SPEC}"
WORKTREE="${PROJECT_ROOT}/runs/${CHALLENGE}/${RUN_LABEL}"

# Session directory
SESSION_DATE="$(date +%Y-%m-%d)"
SESSION_ROOT="${SESSION_DIR:-${PROJECT_ROOT}/sessions/${CHALLENGE}/${SESSION_DATE}}"
CHECKS_DIR="${SESSION_ROOT}/pre-checks"
LOGS_DIR="${SESSION_ROOT}/logs"

if [[ ! -d "$WORKTREE" ]]; then
  echo "Error: Worktree not found: ${WORKTREE}" >&2
  exit 1
fi

mkdir -p "$CHECKS_DIR"

OUTPUT="${CHECKS_DIR}/${RUN_LABEL}.yaml"
GENERIC_OUTPUT="${CHECKS_DIR}/${RUN_LABEL}.generic.yaml"
CHALLENGE_OUTPUT="${CHECKS_DIR}/${RUN_LABEL}.challenge.yaml"

# ============================================================
# 1. Write merged YAML header
# ============================================================

cat > "$OUTPUT" << EOF
# Pre-check results: ${RUN_LABEL}
run: ${CHALLENGE}/${RUN_LABEL}
model: ${MODEL}
spec: ${SPEC}
checked_at: $(date -Iseconds)
EOF

# ============================================================
# 2. Execute run.sh (orchestrator owns this — needs session context)
# ============================================================

cd "$WORKTREE"

if [[ -f "run.sh" ]]; then
  echo "run_sh_exists: true" >> "$OUTPUT"
  chmod +x run.sh 2>/dev/null || true

  RUN_LOG=$(mktemp)
  if timeout 600 bash run.sh > "$RUN_LOG" 2>&1; then
    echo "run_sh_exit_code: 0" >> "$OUTPUT"
  else
    echo "run_sh_exit_code: $?" >> "$OUTPUT"
  fi

  # Capture last 30 lines of output
  echo "run_output_tail: |" >> "$OUTPUT"
  tail -30 "$RUN_LOG" | sed 's/^/  /' >> "$OUTPUT"
  rm -f "$RUN_LOG"
else
  echo "run_sh_exists: false" >> "$OUTPUT"
  echo "run_sh_exit_code: -1" >> "$OUTPUT"
fi

# ============================================================
# 3. Run generic pre-check
# ============================================================

GENERIC_SCRIPT="${SCRIPT_DIR}/pre-check-generic.sh"

if [[ -x "$GENERIC_SCRIPT" ]]; then
  echo "" >&2
  echo "Running generic pre-check..." >&2
  "$GENERIC_SCRIPT" "$WORKTREE" "$GENERIC_OUTPUT"

  # Append to merged YAML (strip header comments from generic output)
  echo "" >> "$OUTPUT"
  echo "# --- Generic checks ---" >> "$OUTPUT"
  sed '/^#/d' "$GENERIC_OUTPUT" >> "$OUTPUT"
else
  echo "Warning: Generic pre-check script not found: ${GENERIC_SCRIPT}" >&2
fi

# ============================================================
# 4. Run challenge-specific pre-check
# ============================================================

CHALLENGE_SCRIPT="${PROJECT_ROOT}/challenges/${CHALLENGE}/pre-check.sh"

if [[ -x "$CHALLENGE_SCRIPT" ]]; then
  echo "" >&2
  echo "Running challenge-specific pre-check (${CHALLENGE})..." >&2
  "$CHALLENGE_SCRIPT" "$WORKTREE" "$CHALLENGE_OUTPUT"

  # Append to merged YAML (strip header comments from challenge output)
  echo "" >> "$OUTPUT"
  echo "# --- Challenge-specific checks ---" >> "$OUTPUT"
  sed '/^#/d' "$CHALLENGE_OUTPUT" >> "$OUTPUT"
else
  echo "Note: No challenge-specific pre-check for '${CHALLENGE}'" >&2
  echo "# No challenge-specific pre-check" > "$CHALLENGE_OUTPUT"
fi

# ============================================================
# 5. Run metadata (wall time from run-single.sh)
# ============================================================

META_FILE="${LOGS_DIR}/${RUN_LABEL}.meta.json"
if [[ -f "$META_FILE" ]]; then
  echo "" >> "$OUTPUT"
  echo "wall_time_seconds: $(jq -r '.wall_time_seconds // "unknown"' "$META_FILE")" >> "$OUTPUT"
fi

echo "" >&2
echo "Pre-checks saved:" >&2
echo "  Generic:   ${GENERIC_OUTPUT}" >&2
echo "  Challenge: ${CHALLENGE_OUTPUT}" >&2
echo "  Merged:    ${OUTPUT}" >&2
