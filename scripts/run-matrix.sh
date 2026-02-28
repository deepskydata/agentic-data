#!/usr/bin/env bash
set -euo pipefail

# Runs all cells of the matrix sequentially.
# Optionally run a subset by passing model and/or spec filters.
#
# Usage:
#   ./scripts/run-matrix.sh <challenge>                              # all 9 runs
#   ./scripts/run-matrix.sh <challenge> --model sonnet               # filter model
#   ./scripts/run-matrix.sh <challenge> --spec a                     # filter spec
#   ./scripts/run-matrix.sh <challenge> --model sonnet --spec b      # combine filters

CHALLENGE="${1:?Usage: run-matrix.sh <challenge> [--model M] [--spec S]}"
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

# Resolve challenge directory (supports exact match or glob)
if [[ -d "${PROJECT_ROOT}/challenges/${CHALLENGE}" ]]; then
  CHALLENGE_DIR="${PROJECT_ROOT}/challenges/${CHALLENGE}"
else
  CHALLENGE_DIR=$(echo "${PROJECT_ROOT}/challenges/${CHALLENGE}"-*)
fi

# Discover specs from challenge directory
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

echo "=== Running matrix for challenge ${CHALLENGE} ==="
echo "Models: ${MODELS[*]}"
echo "Specs:  ${SPECS[*]}"
echo "Total:  ${TOTAL} runs (sequential)"
echo ""

TOTAL_START=$(date +%s)

for spec in "${SPECS[@]}"; do
  for model in "${MODELS[@]}"; do
    CURRENT=$(( CURRENT + 1 ))
    echo "━━━ [${CURRENT}/${TOTAL}] ${model} / spec-${spec} ━━━"
    "${SCRIPT_DIR}/run-single.sh" "$CHALLENGE" "$model" "$spec"
    echo ""
  done
done

TOTAL_END=$(date +%s)
TOTAL_ELAPSED=$(( TOTAL_END - TOTAL_START ))

echo "=== Matrix complete ==="
echo "Runs:       ${TOTAL}"
echo "Total time: $(( TOTAL_ELAPSED / 60 ))m $(( TOTAL_ELAPSED % 60 ))s"
echo ""
echo "Next: ./scripts/evaluate-matrix.sh ${CHALLENGE}"
