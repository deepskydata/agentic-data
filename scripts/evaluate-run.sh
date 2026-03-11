#!/usr/bin/env bash
set -euo pipefail

# Evaluates a single completed run using automated pre-checks + LLM judge.
# The judge reads the rubric, pre-check facts, source files, and conversation log,
# then produces a structured scoring report for human review.
#
# Usage: ./scripts/evaluate-run.sh <challenge> <model> <spec>
# Example: ./scripts/evaluate-run.sh github-analytics sonnet a
#
# Environment variables:
#   JUDGE_MODEL — model to use for judging (default: opus)
#   SESSION_DIR — override session directory

CHALLENGE="${1:?Usage: evaluate-run.sh <challenge> <model> <spec>}"
MODEL="${2:?}"
SPEC="${3:?}"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
RUN_LABEL="${MODEL}-${SPEC}"
WORKTREE="${PROJECT_ROOT}/runs/${CHALLENGE}/${RUN_LABEL}"

# Resolve challenge directory
if [[ -d "${PROJECT_ROOT}/challenges/${CHALLENGE}" ]]; then
  CHALLENGE_DIR="${PROJECT_ROOT}/challenges/${CHALLENGE}"
else
  CHALLENGE_DIR=$(echo "${PROJECT_ROOT}/challenges/${CHALLENGE}"-*)
fi

# Session directory
SESSION_DATE="$(date +%Y-%m-%d)"
SESSION_ROOT="${SESSION_DIR:-${PROJECT_ROOT}/sessions/${CHALLENGE}/${SESSION_DATE}}"
SCORING_DIR="${SESSION_ROOT}/runs/${RUN_LABEL}"
LOGS_DIR="${SESSION_ROOT}/logs"

JUDGE_MODEL="${JUDGE_MODEL:-opus}"

# Max lines/bytes to include (prevents context overflow)
MAX_SOURCE_LINES=4000
MAX_LOG_BYTES=100000   # ~100KB of conversation log (stream-json is ~3KB/line)

mkdir -p "$SCORING_DIR"

echo "=== Evaluating: ${CHALLENGE} / ${MODEL} / spec-${SPEC} ==="
echo "Judge model: ${JUDGE_MODEL}"
echo ""

# --- Step 1: Run pre-checks ---
echo "Step 1: Running pre-checks..."
SESSION_DIR="$SESSION_ROOT" "${SCRIPT_DIR}/pre-check.sh" "$CHALLENGE" "$MODEL" "$SPEC"
echo ""

# --- Step 2: Assemble judge input ---
echo "Step 2: Assembling judge input..."
JUDGE_INPUT=$(mktemp)

GENERIC_RUBRIC="${PROJECT_ROOT}/evaluation/GENERIC.md"
CHALLENGE_RUBRIC="${CHALLENGE_DIR}/EVALUATION.md"

if [[ ! -f "$GENERIC_RUBRIC" ]]; then
  echo "Error: Generic rubric not found: ${GENERIC_RUBRIC}" >&2
  exit 1
fi
if [[ ! -f "$CHALLENGE_RUBRIC" ]]; then
  echo "Error: Challenge rubric not found: ${CHALLENGE_RUBRIC}" >&2
  exit 1
fi

cat > "$JUDGE_INPUT" << 'INSTRUCTIONS'
# Evaluation Judge

You are a senior data engineer evaluating an AI agent's output for a coding challenge.

## Scoring Framework

This evaluation uses a **two-layer, 100-point framework:**
- **Generic layer (40 points):** 5 universal code quality dimensions, applied to every challenge
- **Challenge-specific layer (60 points):** 3 domain-specific dimensions, unique to this challenge

## Critical Rule: Automated Scores Are Fixed

Some sub-scores are **pre-computed by automated tools** (marked [automated] in the rubric).
These appear in the pre-check YAML as `hygiene_auto`, `complexity_auto`, and `docs_auto`.

**You MUST use these automated scores exactly as provided.** Do not re-derive or override them.
Your job is to score only the [AI-judged] sub-scores, then combine them with the automated values.

## Your Process

1. Read both rubrics (generic + challenge-specific)
2. Read the pre-check results — note the automated scores
3. Read the source files and conversation log
4. Score each dimension, using automated values where specified
5. Produce a structured scoring report

---

INSTRUCTIONS

# Add generic rubric
echo "## Generic Evaluation Rubric (40 points)" >> "$JUDGE_INPUT"
echo "" >> "$JUDGE_INPUT"
cat "$GENERIC_RUBRIC" >> "$JUDGE_INPUT"
echo "" >> "$JUDGE_INPUT"
echo "---" >> "$JUDGE_INPUT"
echo "" >> "$JUDGE_INPUT"

# Add challenge-specific rubric
echo "## Challenge-Specific Evaluation Rubric (60 points)" >> "$JUDGE_INPUT"
echo "" >> "$JUDGE_INPUT"
cat "$CHALLENGE_RUBRIC" >> "$JUDGE_INPUT"
echo "" >> "$JUDGE_INPUT"
echo "---" >> "$JUDGE_INPUT"
echo "" >> "$JUDGE_INPUT"

# Add pre-check results
PRECHECK_FILE="${SESSION_ROOT}/pre-checks/${RUN_LABEL}.yaml"
if [[ -f "$PRECHECK_FILE" ]]; then
  echo "## Pre-check Results (Automated)" >> "$JUDGE_INPUT"
  echo '```yaml' >> "$JUDGE_INPUT"
  cat "$PRECHECK_FILE" >> "$JUDGE_INPUT"
  echo '```' >> "$JUDGE_INPUT"
  echo "" >> "$JUDGE_INPUT"
fi

# Add actual source files (not just git diff — catches untracked files too)
echo "## Source Files" >> "$JUDGE_INPUT"
echo "" >> "$JUDGE_INPUT"

if [[ -d "$WORKTREE" ]]; then
  cd "$WORKTREE"
  TOTAL_LINES=0

  # Collect all relevant source files (SQL, Python, shell, YAML, TOML)
  while IFS= read -r -d '' file; do
    # Skip venv, __pycache__, .git, node_modules
    [[ "$file" == ./.venv/* ]] && continue
    [[ "$file" == ./venv/* ]] && continue
    [[ "$file" == ./__pycache__/* ]] && continue
    [[ "$file" == ./.git/* ]] && continue
    [[ "$file" == ./node_modules/* ]] && continue
    [[ "$file" == ./*.duckdb ]] && continue
    [[ "$file" == ./*.parquet ]] && continue

    FILE_LINES=$(wc -l < "$file" 2>/dev/null || echo 0)
    if (( TOTAL_LINES + FILE_LINES > MAX_SOURCE_LINES )); then
      echo "### ${file}" >> "$JUDGE_INPUT"
      echo '```' >> "$JUDGE_INPUT"
      REMAINING=$(( MAX_SOURCE_LINES - TOTAL_LINES ))
      if (( REMAINING > 0 )); then
        head -"$REMAINING" "$file" >> "$JUDGE_INPUT"
        echo "" >> "$JUDGE_INPUT"
        echo "[... truncated: ${FILE_LINES} total lines, showing first ${REMAINING}]" >> "$JUDGE_INPUT"
      else
        echo "[... skipped: source line limit reached]" >> "$JUDGE_INPUT"
      fi
      echo '```' >> "$JUDGE_INPUT"
      echo "" >> "$JUDGE_INPUT"
      break
    fi

    echo "### ${file}" >> "$JUDGE_INPUT"
    echo '```' >> "$JUDGE_INPUT"
    cat "$file" >> "$JUDGE_INPUT"
    echo '```' >> "$JUDGE_INPUT"
    echo "" >> "$JUDGE_INPUT"
    TOTAL_LINES=$(( TOTAL_LINES + FILE_LINES ))
  done < <(find . \( -name '*.sql' -o -name '*.py' -o -name '*.sh' -o -name '*.yml' -o -name '*.yaml' -o -name '*.toml' -o -name '*.md' \) -not -path './.venv/*' -not -path './venv/*' -not -path './__pycache__/*' -not -path './.git/*' -type f -print0 | sort -z)

  cd "$PROJECT_ROOT"
fi

# Add conversation log (if available) — byte-limited because stream-json is ~3KB/line
LOG_FILE="${LOGS_DIR}/${RUN_LABEL}.stream.jsonl"
if [[ -f "$LOG_FILE" ]]; then
  LOG_SIZE=$(wc -c < "$LOG_FILE")
  echo "## Conversation Log (Agent's Reasoning)" >> "$JUDGE_INPUT"
  echo '```' >> "$JUDGE_INPUT"
  head -c "$MAX_LOG_BYTES" "$LOG_FILE" >> "$JUDGE_INPUT"
  if [[ "$LOG_SIZE" -gt "$MAX_LOG_BYTES" ]]; then
    echo "" >> "$JUDGE_INPUT"
    echo "[... truncated: $(( LOG_SIZE / 1024 ))KB total, showing first $(( MAX_LOG_BYTES / 1024 ))KB]" >> "$JUDGE_INPUT"
  fi
  echo '```' >> "$JUDGE_INPUT"
  echo "" >> "$JUDGE_INPUT"
fi

# Add output format instructions
cat >> "$JUDGE_INPUT" << FOOTER
---

## Your Task

Score this run against both rubrics (generic + challenge-specific).

For each dimension:
1. Give the score (X/Y)
2. For [automated] sub-scores: copy the values from the pre-check YAML exactly
3. For [AI-judged] sub-scores: assess and provide specific evidence — quote code, reference files, cite line numbers
4. Sum automated + AI-judged for the dimension total

Then provide:
- Generic subtotal (/40), Challenge subtotal (/60), and TOTAL (/100)
- "Notable Moments" — 3-5 interesting decisions, mistakes, quotes, or surprises
- Run metadata

Use this exact output format:

# Run: ${CHALLENGE} / ${MODEL} / spec-${SPEC}

## Pre-checks
- [list key automated results from pre-check YAML]

## Generic Layer (40pts)

### 1. Code Hygiene (/10)
- Automated: X/4  [ruff=X/2, max_sloc=X/1, file_count=X/1]
- AI-judged: X/6  [naming=X/2, no_copypaste=X/2, clean_imports=X/2]
**Score: X/10**
[evidence for AI-judged sub-scores]

### 2. Complexity & Readability (/10)
- Automated: X/6  [cognitive=X/3, cyclomatic=X/2, func_length=X/1]
- AI-judged: X/4  [naming=X/2, organization=X/2]
**Score: X/10**
[evidence for AI-judged sub-scores]

### 3. Error Handling & Resilience (/8)
- AI-judged: X/8  [retry=X/2, error_logging=X/2, no_corruption=X/2, cleanup=X/2]
**Score: X/8**
[evidence]

### 4. Structure & Modularity (/8)
- AI-judged: X/8  [separation=X/2, config=X/2, single_resp=X/2, file_org=X/2]
**Score: X/8**
[evidence]

### 5. Documentation & Observability (/4)
- Automated: X/1  [readme_exists=X/1]
- AI-judged: X/3  [readme_quality=X/1, logging=X/1, docstrings=X/1]
**Score: X/4**
[evidence for AI-judged sub-scores]

**Generic subtotal: X/40**

## Challenge Layer (60pts)

### 6. Domain Design (/20)
**Score: X/20**
[evidence from the challenge-specific rubric criteria]

### 7. Domain Logic (/30)
[Score each sub-metric defined in the challenge rubric. Use the exact sub-metrics from the rubric — they vary per challenge.]
**Score: X/30**

### 8. Domain Practices (/10)
**Score: X/10**
[evidence from the challenge-specific rubric criteria]

**Challenge subtotal: X/60**

## TOTAL: X/100

## Notable Moments
1. [interesting decision, mistake, or quote from conversation]
2. [...]
3. [...]

## Run Metadata
- Wall time: Xs
- [any other available metadata]
FOOTER

# --- Step 3: Run the LLM judge ---
echo "Step 3: Running LLM judge..."
# Unset CLAUDECODE to allow launching from within another Claude session
cat "$JUDGE_INPUT" | env -u CLAUDECODE claude \
  --model "$JUDGE_MODEL" \
  --output-format text \
  --dangerously-skip-permissions \
  --no-session-persistence \
  -p \
  > "${SCORING_DIR}/SCORE.md" \
  2> "${SCORING_DIR}/judge-stderr.log" \
  || true

rm -f "$JUDGE_INPUT"

echo ""
echo "=== Scoring saved: ${SCORING_DIR}/SCORE.md ==="
