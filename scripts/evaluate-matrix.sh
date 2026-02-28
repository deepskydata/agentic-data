#!/usr/bin/env bash
set -euo pipefail

# Evaluates all completed runs using pre-checks + LLM judge.
# Runs sequentially — each evaluation costs an Opus API call.
#
# Usage:
#   ./scripts/evaluate-matrix.sh <challenge>                     # all runs
#   ./scripts/evaluate-matrix.sh <challenge> --model sonnet      # filter model
#   ./scripts/evaluate-matrix.sh <challenge> --spec a            # filter spec

CHALLENGE="${1:?Usage: evaluate-matrix.sh <challenge> [--model M] [--spec S]}"
shift

# Parse optional filters
FILTER_MODEL=""
FILTER_SPEC=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --model) FILTER_MODEL="$2"; shift 2 ;;
    --spec) FILTER_SPEC="$2"; shift 2 ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

ALL_MODELS=(haiku sonnet opus)

# Resolve challenge directory
if [[ -d "${PROJECT_ROOT}/challenges/${CHALLENGE}" ]]; then
  CHALLENGE_DIR="${PROJECT_ROOT}/challenges/${CHALLENGE}"
else
  CHALLENGE_DIR=$(echo "${PROJECT_ROOT}/challenges/${CHALLENGE}"-*)
fi

# Discover specs
ALL_SPECS=()
for spec_file in "${CHALLENGE_DIR}"/SPEC-*.md; do
  if [[ -f "$spec_file" ]]; then
    letter=$(basename "$spec_file" | sed 's/SPEC-\(.\)\.md/\1/' | tr '[:upper:]' '[:lower:]')
    ALL_SPECS+=("$letter")
  fi
done

# Apply filters
if [[ -n "$FILTER_MODEL" ]]; then MODELS=("$FILTER_MODEL"); else MODELS=("${ALL_MODELS[@]}"); fi
if [[ -n "$FILTER_SPEC" ]]; then SPECS=("$FILTER_SPEC"); else SPECS=("${ALL_SPECS[@]}"); fi

TOTAL=$(( ${#MODELS[@]} * ${#SPECS[@]} ))
CURRENT=0

echo "=== Evaluating matrix for challenge ${CHALLENGE} ==="
echo "Models: ${MODELS[*]}"
echo "Specs:  ${SPECS[*]}"
echo "Total:  ${TOTAL} evaluations"
echo "Judge:  ${JUDGE_MODEL:-opus}"
echo ""

for spec in "${SPECS[@]}"; do
  for model in "${MODELS[@]}"; do
    CURRENT=$(( CURRENT + 1 ))
    echo "━━━ [${CURRENT}/${TOTAL}] Evaluating: ${model} / spec-${spec} ━━━"
    "${SCRIPT_DIR}/evaluate-run.sh" "$CHALLENGE" "$model" "$spec"
    echo ""
  done
done

echo "=== All evaluations complete ==="
echo ""
echo "Next: ./scripts/collect-results.sh ${CHALLENGE}"
