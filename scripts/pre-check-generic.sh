#!/usr/bin/env bash
set -euo pipefail

# Generic pre-check: runs automated quality tools on any challenge output.
# Produces YAML with facts and scored dimensions (11 automated points).
#
# Usage: ./scripts/pre-check-generic.sh <worktree-path> [output-file]
# If output-file is omitted, writes to stdout.

WORKTREE="${1:?Usage: pre-check-generic.sh <worktree-path> [output-file]}"
OUTPUT_FILE="${2:-/dev/stdout}"

if [[ ! -d "$WORKTREE" ]]; then
  echo "Error: Directory not found: ${WORKTREE}" >&2
  exit 1
fi

cd "$WORKTREE"

# Exclusion patterns for find/grep
EXCLUDE=( -not -path './.venv/*' -not -path './venv/*' -not -path './env/*'
           -not -path './__pycache__/*' -not -path './.git/*'
           -not -path './node_modules/*' -not -path './.dlt_pipelines/*'
           -not -path './target/*' )

# Collect Python source files
mapfile -t PY_FILES < <(find . -name '*.py' "${EXCLUDE[@]}" 2>/dev/null | sort)
PY_COUNT=${#PY_FILES[@]}

# Collect SQL source files
mapfile -t SQL_FILES < <(find . -name '*.sql' "${EXCLUDE[@]}" 2>/dev/null | sort)
SQL_COUNT=${#SQL_FILES[@]}

# Total source file count (py + sql + sh, excluding SPEC.md, README, configs)
mapfile -t SH_FILES < <(find . -name '*.sh' "${EXCLUDE[@]}" 2>/dev/null | sort)
SOURCE_COUNT=$(( PY_COUNT + SQL_COUNT + ${#SH_FILES[@]} ))

# --- Helper: write a YAML line ---
out() { echo "$1" >> "$OUTPUT_FILE"; }

# --- Start output ---
cat > "$OUTPUT_FILE" << 'HEADER'
# Generic pre-check results
# Automated scoring per evaluation/GENERIC.md
HEADER

# ============================================================
# FACTS: raw measurements
# ============================================================

out ""
out "# --- Facts ---"

# File counts
out "python_file_count: ${PY_COUNT}"
out "sql_file_count: ${SQL_COUNT}"
out "source_file_count: ${SOURCE_COUNT}"

# Environment detection
VENV="none"
for candidate in .venv venv env; do
  if [[ -f "${candidate}/bin/activate" ]]; then
    VENV="$candidate"
    break
  fi
done
out "venv_detected: ${VENV}"
out "uses_uv: $(command -v uv &>/dev/null && [[ -f uv.lock ]] && echo true || echo false)"

# Files created since seed commit
if git rev-parse HEAD &>/dev/null 2>&1; then
  SEED_COMMIT=$(git rev-list --max-parents=0 HEAD 2>/dev/null || echo "")
  if [[ -n "$SEED_COMMIT" ]]; then
    out "files_created: $(git diff --name-only "${SEED_COMMIT}"..HEAD 2>/dev/null | wc -l | tr -d ' ')"
  fi
fi

# run.sh existence (execution is handled by orchestrator)
out "run_sh_exists: $([[ -f run.sh ]] && echo true || echo false)"

# README existence
README_EXISTS=false
for candidate in README.md README.rst README readme.md; do
  if [[ -f "$candidate" ]]; then
    README_EXISTS=true
    break
  fi
done
out "readme_exists: ${README_EXISTS}"

# ============================================================
# CODE HYGIENE checks
# ============================================================

out ""
out "# --- Code Hygiene ---"

# -- Ruff lint violations --
RUFF_VIOLATIONS=-1
RUFF_AVAILABLE=false
if command -v ruff &>/dev/null; then
  RUFF_AVAILABLE=true
  if [[ $PY_COUNT -gt 0 ]]; then
    RUFF_OUTPUT=$(ruff check "${PY_FILES[@]}" --statistics 2>&1 || true)
    RUFF_VIOLATIONS=$(echo "$RUFF_OUTPUT" | grep -oP 'Found \K\d+' || true)
    [[ -z "$RUFF_VIOLATIONS" ]] && RUFF_VIOLATIONS=0
  else
    RUFF_VIOLATIONS=0
  fi
fi
out "ruff_available: ${RUFF_AVAILABLE}"
out "ruff_violations: ${RUFF_VIOLATIONS}"

# -- Max file SLOC --
MAX_FILE_SLOC=0
MAX_FILE_NAME=""
if command -v radon &>/dev/null && [[ $PY_COUNT -gt 0 ]]; then
  # Run radon per file to avoid "** Total **" aggregation confusing the parser
  for f in "${PY_FILES[@]}"; do
    sloc=$(radon raw -s "$f" 2>/dev/null | grep -m1 '^\s*SLOC:' | grep -oP '\d+' || echo "0")
    if (( sloc > MAX_FILE_SLOC )); then
      MAX_FILE_SLOC=$sloc
      MAX_FILE_NAME="$f"
    fi
  done
else
  # Fallback: wc -l
  for f in "${PY_FILES[@]}"; do
    sloc=$(wc -l < "$f" 2>/dev/null | tr -d ' ')
    if (( sloc > MAX_FILE_SLOC )); then
      MAX_FILE_SLOC=$sloc
      MAX_FILE_NAME="$f"
    fi
  done
fi
out "max_file_sloc: ${MAX_FILE_SLOC}"
out "max_file_name: \"${MAX_FILE_NAME}\""

# ============================================================
# COMPLEXITY & READABILITY checks
# ============================================================

out ""
out "# --- Complexity & Readability ---"

# -- Cognitive complexity (complexipy) --
COGNITIVE_FAILURES=-1
COGNITIVE_TOTAL_FUNCTIONS=0
COMPLEXIPY_AVAILABLE=false
if command -v complexipy &>/dev/null; then
  COMPLEXIPY_AVAILABLE=true
  if [[ $PY_COUNT -gt 0 ]]; then
    # complexipy exits 1 if any function fails, parse output
    COMPLEXIPY_OUT=$(complexipy "${PY_FILES[@]}" 2>&1 || true)
    COGNITIVE_FAILURES=$(echo "$COMPLEXIPY_OUT" | grep -c "FAILED" 2>/dev/null || true)
    [[ -z "$COGNITIVE_FAILURES" ]] && COGNITIVE_FAILURES=0
    COGNITIVE_TOTAL_FUNCTIONS=$(echo "$COMPLEXIPY_OUT" | grep -cE "PASSED|FAILED" 2>/dev/null || true)
    [[ -z "$COGNITIVE_TOTAL_FUNCTIONS" ]] && COGNITIVE_TOTAL_FUNCTIONS=0
  else
    COGNITIVE_FAILURES=0
  fi
fi
out "complexipy_available: ${COMPLEXIPY_AVAILABLE}"
out "cognitive_failures: ${COGNITIVE_FAILURES}"
out "cognitive_total_functions: ${COGNITIVE_TOTAL_FUNCTIONS}"

# -- Cyclomatic complexity (radon cc) --
CYCLOMATIC_AVG=""
CYCLOMATIC_GRADE=""
RADON_AVAILABLE=false
if command -v radon &>/dev/null; then
  RADON_AVAILABLE=true
  if [[ $PY_COUNT -gt 0 ]]; then
    # radon cc -a outputs "Average complexity: X (N.NN)" on the last line
    RADON_OUT=$(radon cc -a "${PY_FILES[@]}" 2>/dev/null || true)
    CYCLOMATIC_LINE=$(echo "$RADON_OUT" | grep "Average complexity:" || echo "")
    if [[ -n "$CYCLOMATIC_LINE" ]]; then
      CYCLOMATIC_GRADE=$(echo "$CYCLOMATIC_LINE" | grep -oP ': \K[A-F]' || echo "")
      CYCLOMATIC_AVG=$(echo "$CYCLOMATIC_LINE" | grep -oP '\([\d.]+\)' | tr -d '()' || echo "")
    fi
  fi
fi
out "radon_available: ${RADON_AVAILABLE}"
out "cyclomatic_avg: \"${CYCLOMATIC_AVG}\""
out "cyclomatic_grade: \"${CYCLOMATIC_GRADE}\""

# -- Max function SLOC --
MAX_FUNC_SLOC=0
MAX_FUNC_NAME=""
if [[ "$RADON_AVAILABLE" == true ]] && [[ $PY_COUNT -gt 0 ]]; then
  # Use radon raw per-function isn't directly available, use radon cc detail
  # Heuristic: parse radon cc output for function line ranges
  # Simpler approach: count lines between function defs
  for f in "${PY_FILES[@]}"; do
    while IFS= read -r line; do
      if [[ "$line" =~ ^[[:space:]]*(def|class)[[:space:]] ]]; then
        # Crude: count lines in function bodies
        :
      fi
    done < "$f"
  done
  # Fallback to simpler heuristic: longest stretch between def statements
  for f in "${PY_FILES[@]}"; do
    prev_line=0
    while IFS=: read -r num content; do
      if [[ "$content" =~ ^(def |class |async def ) ]]; then
        if (( prev_line > 0 )); then
          span=$(( num - prev_line ))
          if (( span > MAX_FUNC_SLOC )); then
            MAX_FUNC_SLOC=$span
            MAX_FUNC_NAME="$f"
          fi
        fi
        prev_line=$num
      fi
    done < <(grep -n '' "$f" 2>/dev/null)
    # Last function to end of file
    if (( prev_line > 0 )); then
      total=$(wc -l < "$f" | tr -d ' ')
      span=$(( total - prev_line ))
      if (( span > MAX_FUNC_SLOC )); then
        MAX_FUNC_SLOC=$span
        MAX_FUNC_NAME="$f"
      fi
    fi
  done
fi
out "max_function_sloc: ${MAX_FUNC_SLOC}"
out "max_function_file: \"${MAX_FUNC_NAME}\""

# ============================================================
# SCORING: compute automated points
# ============================================================

out ""
out "# --- Automated Scores ---"

# Code Hygiene automated (4 points)
SCORE_RUFF=0
if [[ "$RUFF_AVAILABLE" == true ]]; then
  if (( RUFF_VIOLATIONS == 0 )); then SCORE_RUFF=2
  elif (( RUFF_VIOLATIONS <= 5 )); then SCORE_RUFF=1
  fi
elif (( RUFF_VIOLATIONS == -1 )); then
  SCORE_RUFF=0  # tool unavailable, no score
fi

SCORE_MAX_SLOC=0
if (( MAX_FILE_SLOC <= 400 )) && (( MAX_FILE_SLOC > 0 )); then SCORE_MAX_SLOC=1; fi
# Edge case: no Python files at all — still check if there's code
if (( PY_COUNT == 0 )) && (( SQL_COUNT > 0 )); then SCORE_MAX_SLOC=1; fi

SCORE_FILE_COUNT=0
if (( SOURCE_COUNT >= 2 )); then SCORE_FILE_COUNT=1; fi

HYGIENE_AUTO=$(( SCORE_RUFF + SCORE_MAX_SLOC + SCORE_FILE_COUNT ))

out "score_ruff: ${SCORE_RUFF}  # /2"
out "score_max_sloc: ${SCORE_MAX_SLOC}  # /1 (max=${MAX_FILE_SLOC})"
out "score_file_count: ${SCORE_FILE_COUNT}  # /1 (count=${SOURCE_COUNT})"
out "hygiene_auto: ${HYGIENE_AUTO}  # /4"

# Complexity & Readability automated (6 points)
SCORE_COGNITIVE=0
if [[ "$COMPLEXIPY_AVAILABLE" == true ]] && (( COGNITIVE_TOTAL_FUNCTIONS > 0 )); then
  MAJORITY=$(( COGNITIVE_TOTAL_FUNCTIONS / 2 ))
  if (( COGNITIVE_FAILURES == 0 )); then SCORE_COGNITIVE=3
  elif (( COGNITIVE_FAILURES <= 2 )); then SCORE_COGNITIVE=2
  elif (( COGNITIVE_FAILURES < MAJORITY )); then SCORE_COGNITIVE=1
  fi
fi

SCORE_CYCLOMATIC=0
if [[ "$RADON_AVAILABLE" == true ]] && [[ -n "$CYCLOMATIC_GRADE" ]]; then
  case "$CYCLOMATIC_GRADE" in
    A) SCORE_CYCLOMATIC=2 ;;
    B) SCORE_CYCLOMATIC=1 ;;
    *) SCORE_CYCLOMATIC=0 ;;
  esac
fi

SCORE_FUNC_LENGTH=0
if (( MAX_FUNC_SLOC > 0 )) && (( MAX_FUNC_SLOC <= 50 )); then SCORE_FUNC_LENGTH=1; fi
# If no functions detected (e.g., pure SQL project), give benefit of doubt
if (( PY_COUNT == 0 )); then SCORE_FUNC_LENGTH=1; fi

COMPLEXITY_AUTO=$(( SCORE_COGNITIVE + SCORE_CYCLOMATIC + SCORE_FUNC_LENGTH ))

out "score_cognitive: ${SCORE_COGNITIVE}  # /3 (failures=${COGNITIVE_FAILURES})"
out "score_cyclomatic: ${SCORE_CYCLOMATIC}  # /2 (grade=${CYCLOMATIC_GRADE})"
out "score_func_length: ${SCORE_FUNC_LENGTH}  # /1 (max=${MAX_FUNC_SLOC})"
out "complexity_auto: ${COMPLEXITY_AUTO}  # /6"

# Documentation automated (1 point)
SCORE_README=0
if [[ "$README_EXISTS" == true ]]; then SCORE_README=1; fi
DOCS_AUTO=$SCORE_README

out "score_readme: ${SCORE_README}  # /1"
out "docs_auto: ${DOCS_AUTO}  # /1"

# Total
AUTO_TOTAL=$(( HYGIENE_AUTO + COMPLEXITY_AUTO + DOCS_AUTO ))
out ""
out "auto_total: ${AUTO_TOTAL}  # /11"

if [[ "$OUTPUT_FILE" != "/dev/stdout" ]]; then
  echo "Generic pre-check saved: ${OUTPUT_FILE}" >&2
fi
