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

# Max lines of source/log to include (prevents context overflow)
MAX_SOURCE_LINES=4000
MAX_LOG_LINES=2000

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

cat > "$JUDGE_INPUT" << 'INSTRUCTIONS'
# Evaluation Judge

You are a senior data engineer evaluating an AI agent's output for a coding challenge. Score the submission objectively against the rubric. Be precise about what works and what doesn't. When something is wrong, explain exactly what's wrong and what the correct approach would be.

Read carefully:
1. The evaluation rubric (your scoring guide)
2. The pre-check results (automated facts)
3. The actual source files the agent produced
4. The conversation log (the agent's reasoning and decisions)

Then produce a structured scoring report.

---

INSTRUCTIONS

# Add rubric
echo "## Evaluation Rubric" >> "$JUDGE_INPUT"
echo "" >> "$JUDGE_INPUT"
cat "${CHALLENGE_DIR}/EVALUATION.md" >> "$JUDGE_INPUT"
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

# Add conversation log (if available)
LOG_FILE="${LOGS_DIR}/${RUN_LABEL}.stream.jsonl"
if [[ -f "$LOG_FILE" ]]; then
  echo "## Conversation Log (Agent's Reasoning)" >> "$JUDGE_INPUT"
  echo '```' >> "$JUDGE_INPUT"
  head -"$MAX_LOG_LINES" "$LOG_FILE" >> "$JUDGE_INPUT"
  TOTAL_LOG_LINES=$(wc -l < "$LOG_FILE")
  if [[ "$TOTAL_LOG_LINES" -gt "$MAX_LOG_LINES" ]]; then
    echo "" >> "$JUDGE_INPUT"
    echo "[... truncated: ${TOTAL_LOG_LINES} total lines, showing first ${MAX_LOG_LINES}]" >> "$JUDGE_INPUT"
  fi
  echo '```' >> "$JUDGE_INPUT"
  echo "" >> "$JUDGE_INPUT"
fi

# Add output format instructions
cat >> "$JUDGE_INPUT" << FOOTER
---

## Your Task

Score this run against the rubric. For each rubric section:
1. Give the score (X/Y)
2. Provide specific evidence from the code — quote SQL, reference file names, cite line numbers
3. For metric logic: explicitly state whether the implementation is correct or what's wrong

Then provide:
- TOTAL score out of 100
- "Notable Moments" — 3-5 interesting decisions, mistakes, quotes, or surprises from the conversation log
- Cost/performance data from the metadata

Use this exact output format:

# Run: ${CHALLENGE} / ${MODEL} / spec-${SPEC}

## Pre-checks
- [list key automated results]

## Scoring

### 1. End-to-end (/25)
**Score: X/25**
[evidence and explanation]

### 2. Data Model Design (/20)
**Score: X/20**
[evidence: grain choice, date spine presence, naming, structure]

### 3. Metric Logic (/30)
- **Cohort responsiveness (12):** X/12 — [quote the SQL, explain if cohort-based or naive]
- **Rolling windows (6):** X/6 — [which date fields used, correct windows?]
- **Bus factor (6):** X/6 — [cumulative 50% logic or simplified?]
- **Gini coefficient (3):** X/3 — [formula correct? null handling?]
- **PR merge rate (3):** X/3 — [denominator correct?]

### 4. Engineering Practices (/10)
**Score: X/10**
[separation of concerns? pagination/rate limiting? naming? validation? dependency management? tool choice rationale?]

### 5. Code Quality (/15)
**Score: X/15**
[readability, CTE usage, abstraction level, anti-patterns]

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
