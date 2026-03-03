#!/usr/bin/env bash
set -euo pipefail

# Collects scoring files into a summary matrix.
# Extracts total scores from SCORE.md files and builds a model × spec comparison table.
#
# Usage: ./scripts/collect-results.sh <challenge>
# Environment variables:
#   SESSION_DIR — override session directory

CHALLENGE="${1:?Usage: collect-results.sh <challenge>}"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Session directory
SESSION_DATE="$(date +%Y-%m-%d)"
SESSION_ROOT="${SESSION_DIR:-${PROJECT_ROOT}/sessions/${CHALLENGE}/${SESSION_DATE}}"
LOGS_DIR="${SESSION_ROOT}/logs"

MODELS=(haiku sonnet opus)

# Resolve challenge directory
if [[ -d "${PROJECT_ROOT}/challenges/${CHALLENGE}" ]]; then
  CHALLENGE_DIR="${PROJECT_ROOT}/challenges/${CHALLENGE}"
else
  CHALLENGE_DIR=$(echo "${PROJECT_ROOT}/challenges/${CHALLENGE}"-*)
fi

# Discover specs
SPECS=()
for spec_file in "${CHALLENGE_DIR}"/SPEC-*.md; do
  if [[ -f "$spec_file" ]]; then
    letter=$(basename "$spec_file" | sed 's/SPEC-\(.\)\.md/\1/' | tr '[:upper:]' '[:lower:]')
    SPECS+=("$letter")
  fi
done

OUTPUT="${SESSION_ROOT}/RESULTS.md"

# --- Build header ---
cat > "$OUTPUT" << HEADER
# Results: ${CHALLENGE}

Session: $(basename "$SESSION_ROOT")

## Scoring Matrix

HEADER

# --- Score table ---
# Build header row dynamically from specs
HEADER_ROW="|  |"
SEPARATOR="|---|"
for spec in "${SPECS[@]}"; do
  SPEC_UPPER=$(echo "$spec" | tr '[:lower:]' '[:upper:]')
  HEADER_ROW+=" Spec ${SPEC_UPPER} |"
  SEPARATOR+="---|"
done

echo "$HEADER_ROW" >> "$OUTPUT"
echo "$SEPARATOR" >> "$OUTPUT"

for model in "${MODELS[@]}"; do
  MODEL_DISPLAY="$(echo "${model}" | sed 's/./\U&/')"
  row="| **${MODEL_DISPLAY}** |"

  for spec in "${SPECS[@]}"; do
    score_file="${SESSION_ROOT}/runs/${model}-${spec}/SCORE.md"
    if [[ -f "$score_file" ]]; then
      total=$(grep -oP 'TOTAL:\s*\K\d+' "$score_file" 2>/dev/null | head -1 || echo "?")
      generic=$(grep -oP 'Generic subtotal:\s*\K\d+' "$score_file" 2>/dev/null | head -1 || true)
      challenge=$(grep -oP 'Challenge subtotal:\s*\K\d+' "$score_file" 2>/dev/null | head -1 || true)
      if [[ -n "$generic" ]] && [[ -n "$challenge" ]]; then
        row+=" ${generic}+${challenge}=${total} |"
      else
        row+=" ${total}/100 |"
      fi
    else
      row+=" — |"
    fi
  done

  echo "$row" >> "$OUTPUT"
done

# --- Cost/time table ---
echo "" >> "$OUTPUT"
echo "### Cost & Time" >> "$OUTPUT"
echo "" >> "$OUTPUT"

echo "$HEADER_ROW" >> "$OUTPUT"
echo "$SEPARATOR" >> "$OUTPUT"

for model in "${MODELS[@]}"; do
  MODEL_DISPLAY="$(echo "${model}" | sed 's/./\U&/')"
  row="| **${MODEL_DISPLAY}** |"

  for spec in "${SPECS[@]}"; do
    meta_file="${LOGS_DIR}/${model}-${spec}.meta.json"
    if [[ -f "$meta_file" ]]; then
      wall_time=$(jq -r '.wall_time_seconds // "?"' "$meta_file")
      if [[ "$wall_time" != "?" ]]; then
        mins=$(( wall_time / 60 ))
        secs=$(( wall_time % 60 ))
        row+=" ${mins}m${secs}s |"
      else
        row+=" ? |"
      fi
    else
      row+=" — |"
    fi
  done

  echo "$row" >> "$OUTPUT"
done

# --- Individual scores ---
echo "" >> "$OUTPUT"
echo "---" >> "$OUTPUT"
echo "" >> "$OUTPUT"
echo "## Individual Run Reports" >> "$OUTPUT"
echo "" >> "$OUTPUT"

for spec in "${SPECS[@]}"; do
  for model in "${MODELS[@]}"; do
    score_file="${SESSION_ROOT}/runs/${model}-${spec}/SCORE.md"
    if [[ -f "$score_file" ]]; then
      echo "### ${model} / spec-${spec}" >> "$OUTPUT"
      echo "" >> "$OUTPUT"
      cat "$score_file" >> "$OUTPUT"
      echo "" >> "$OUTPUT"
      echo "---" >> "$OUTPUT"
      echo "" >> "$OUTPUT"
    fi
  done
done

echo "=== Results saved: ${OUTPUT} ==="
echo ""
head -30 "$OUTPUT"
echo ""
echo "[full report: ${OUTPUT}]"
