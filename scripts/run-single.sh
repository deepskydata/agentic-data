#!/usr/bin/env bash
set -euo pipefail

# Runs a single cell of the matrix: one model × one spec variant.
# Claude Code runs in non-interactive print mode — no follow-up, no coaching.
#
# Usage: ./scripts/run-single.sh <challenge> <model> <spec>
# Example: ./scripts/run-single.sh github-analytics sonnet a
#
# Environment variables:
#   MAX_BUDGET_USD — max dollar spend per run (default: 5.00)
#   SESSION_DIR    — override session output directory
#   GITHUB_TOKEN   — required for the agent to access GitHub API

CHALLENGE="${1:?Usage: run-single.sh <challenge> <model> <spec>}"
MODEL="${2:?Usage: run-single.sh <challenge> <model> <spec>}"
SPEC="${3:?Usage: run-single.sh <challenge> <model> <spec>}"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
RUNS_DIR="${PROJECT_ROOT}/runs/${CHALLENGE}"
WORKTREE="${RUNS_DIR}/${MODEL}-${SPEC}"

# Session directory: override with SESSION_DIR env var, or default to sessions/{challenge}/{date}
SESSION_DATE="$(date +%Y-%m-%d)"
SESSION_ROOT="${SESSION_DIR:-${PROJECT_ROOT}/sessions/${CHALLENGE}/${SESSION_DATE}}"
LOGS_DIR="${SESSION_ROOT}/logs"

# Hard caps
MAX_BUDGET_USD="${MAX_BUDGET_USD:-5.00}"

# Run label used for log filenames
RUN_LABEL="${MODEL}-${SPEC}"

# Validate
if [[ ! -d "$WORKTREE" ]]; then
  echo "Error: Worktree not found: ${WORKTREE}"
  echo "Run setup-worktrees.sh first."
  exit 1
fi

mkdir -p "$LOGS_DIR"

# Skip if already completed (meta.json exists)
if [[ -f "${LOGS_DIR}/${RUN_LABEL}.meta.json" ]]; then
  echo "=== Skipping: ${CHALLENGE} / ${MODEL} / spec-${SPEC} (already completed) ==="
  exit 0
fi

# The prompt — identical for all runs
PROMPT="Read SPEC.md and build the complete solution. Run it to verify it works."

echo "=== Running: ${CHALLENGE} / ${MODEL} / spec-${SPEC} ==="
echo "Worktree:    ${WORKTREE}"
echo "Session:     ${SESSION_ROOT}"
echo "Max budget:  \$${MAX_BUDGET_USD}"
echo "Started:     $(date -Iseconds)"
echo ""

START_TIME=$(date +%s)

# Ensure .env exists in worktree (agent needs GITHUB_TOKEN)
if [[ -n "${GITHUB_TOKEN:-}" ]] && [[ ! -f "${WORKTREE}/.env" ]]; then
  echo "GITHUB_TOKEN=${GITHUB_TOKEN}" > "${WORKTREE}/.env"
fi

# Run Claude Code in non-interactive print mode
# --print (-p): single prompt, no follow-up possible
# --output-format stream-json: structured output with token counts
# --max-budget-usd: hard cap on API spend
# --dangerously-skip-permissions: unattended operation (isolated worktree)
# --no-session-persistence: don't clutter session history
# --strict-mcp-config: no MCP servers (isolated runs)
cd "$WORKTREE"

# Unset CLAUDECODE to allow launching from within another Claude session
env -u CLAUDECODE claude \
  --model "$MODEL" \
  --max-budget-usd "$MAX_BUDGET_USD" \
  --output-format stream-json \
  --verbose \
  --dangerously-skip-permissions \
  --no-session-persistence \
  --mcp-config '{"mcpServers":{}}' --strict-mcp-config \
  -p "$PROMPT" \
  > "${LOGS_DIR}/${RUN_LABEL}.stream.jsonl" \
  2> "${LOGS_DIR}/${RUN_LABEL}.stderr.log" \
  || true

END_TIME=$(date +%s)
ELAPSED=$(( END_TIME - START_TIME ))

# Save run metadata
cat > "${LOGS_DIR}/${RUN_LABEL}.meta.json" << EOF
{
  "challenge": "${CHALLENGE}",
  "model": "${MODEL}",
  "spec": "${SPEC}",
  "prompt": "Read SPEC.md and build the complete solution. Run it to verify it works.",
  "max_budget_usd": ${MAX_BUDGET_USD},
  "wall_time_seconds": ${ELAPSED},
  "started_at": "$(date -Iseconds -d @${START_TIME})",
  "finished_at": "$(date -Iseconds -d @${END_TIME})"
}
EOF

# Capture git diff against seed
SEED_COMMIT=$(git rev-list --max-parents=0 HEAD)
git diff "${SEED_COMMIT}"..HEAD --stat > "${LOGS_DIR}/${RUN_LABEL}.diff-stat.txt" 2>/dev/null || true
git diff "${SEED_COMMIT}"..HEAD > "${LOGS_DIR}/${RUN_LABEL}.diff.txt" 2>/dev/null || true

echo ""
echo "=== Done: ${MODEL} / spec-${SPEC} ==="
echo "Wall time: $(( ELAPSED / 60 ))m $(( ELAPSED % 60 ))s"
echo "Log:       ${LOGS_DIR}/${RUN_LABEL}.stream.jsonl"
echo "Diff:      ${LOGS_DIR}/${RUN_LABEL}.diff-stat.txt"
