#!/usr/bin/env bash
set -euo pipefail

# Runs automated mechanical checks on a completed run.
# Produces a YAML facts file used by the LLM judge.
#
# Usage: ./scripts/pre-check.sh <challenge> <model> <spec>
# Example: ./scripts/pre-check.sh github-analytics sonnet a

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
  echo "Error: Worktree not found: ${WORKTREE}"
  exit 1
fi

mkdir -p "$CHECKS_DIR"
cd "$WORKTREE"

OUTPUT="${CHECKS_DIR}/${RUN_LABEL}.yaml"

# --- Header ---
cat > "$OUTPUT" << EOF
# Pre-check results: ${RUN_LABEL}
run: ${CHALLENGE}/${RUN_LABEL}
model: ${MODEL}
spec: ${SPEC}
checked_at: $(date -Iseconds)
EOF

# --- 1. Does run.sh exist and execute? ---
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

# --- 2. File statistics ---
SEED_COMMIT=$(git rev-list --max-parents=0 HEAD)
echo "files_created: $(git diff --name-only "${SEED_COMMIT}"..HEAD 2>/dev/null | wc -l | tr -d ' ')" >> "$OUTPUT"

# --- 3. Environment & project structure checks ---
# Detect venv / uv environment
VENV_ACTIVATED=false
VENV_PYTHON=""
for venv_candidate in .venv venv env; do
  if [[ -f "${venv_candidate}/bin/activate" ]]; then
    # shellcheck disable=SC1090
    source "${venv_candidate}/bin/activate"
    VENV_ACTIVATED=true
    VENV_PYTHON="${venv_candidate}/bin/python"
    echo "venv_detected: ${venv_candidate}" >> "$OUTPUT"
    break
  fi
done
if [[ "$VENV_ACTIVATED" == false ]]; then
  echo "venv_detected: none" >> "$OUTPUT"
fi

# Detect tool choices
echo "uses_uv: $(command -v uv &>/dev/null && [[ -f uv.lock ]] && echo true || echo false)" >> "$OUTPUT"

# dbt project (optional — agent may or may not use dbt)
DBT_DIR=""
for candidate in transform dbt .; do
  if [[ -f "${candidate}/dbt_project.yml" ]]; then
    DBT_DIR="$candidate"
    break
  fi
done

if [[ -n "$DBT_DIR" ]]; then
  echo "has_dbt_project: true" >> "$OUTPUT"
  echo "dbt_project_dir: ${DBT_DIR}" >> "$OUTPUT"

  cd "$DBT_DIR"
  MODEL_COUNT=$(find models -name '*.sql' 2>/dev/null | wc -l | tr -d ' ')
  echo "dbt_model_count: ${MODEL_COUNT}" >> "$OUTPUT"

  if [[ "$VENV_ACTIVATED" == false ]] && [[ -f ".venv/bin/activate" ]]; then
    # shellcheck disable=SC1091
    source ".venv/bin/activate"
  fi

  if command -v dbt &>/dev/null; then
    if dbt compile --quiet > /dev/null 2>&1; then
      echo "dbt_compile: pass" >> "$OUTPUT"
    else
      echo "dbt_compile: fail" >> "$OUTPUT"
    fi
  else
    echo "dbt_compile: skipped  # dbt not found on PATH" >> "$OUTPUT"
  fi
  cd "$WORKTREE"
else
  echo "has_dbt_project: false" >> "$OUTPUT"
fi

# Count SQL files anywhere in the project
SQL_COUNT=$(find . -name '*.sql' -not -path './.venv/*' -not -path './venv/*' 2>/dev/null | wc -l | tr -d ' ')
echo "sql_file_count: ${SQL_COUNT}" >> "$OUTPUT"

# Count Python files (excluding venv)
PY_COUNT=$(find . -name '*.py' -not -path './.venv/*' -not -path './venv/*' 2>/dev/null | wc -l | tr -d ' ')
echo "python_file_count: ${PY_COUNT}" >> "$OUTPUT"

# Detect database files
for db_type in "*.duckdb" "*.db" "*.sqlite" "*.parquet"; do
  count=$(find . -name "$db_type" -not -path './.venv/*' 2>/dev/null | wc -l | tr -d ' ')
  if [[ "$count" -gt 0 ]]; then
    echo "has_${db_type//\*/}files: true  # ${count} found" >> "$OUTPUT"
  fi
done

# --- 4. DuckDB inspection ---
# Find DuckDB database and query it for table info and row counts
DUCKDB_FILE=""
for candidate in $(find . -name '*.duckdb' -not -path './.venv/*' 2>/dev/null | head -5); do
  DUCKDB_FILE="$candidate"
  break
done

if [[ -n "$DUCKDB_FILE" ]] && [[ -n "$VENV_PYTHON" ]] && "$VENV_PYTHON" -c "import duckdb" 2>/dev/null; then
  echo "duckdb_file: ${DUCKDB_FILE}" >> "$OUTPUT"

  # Get table list and row counts
  TABLES=$("$VENV_PYTHON" -c "
import duckdb
con = duckdb.connect('${DUCKDB_FILE}', read_only=True)
tables = con.execute(\"\"\"
  SELECT table_schema, table_name
  FROM information_schema.tables
  WHERE table_type = 'BASE TABLE'
  ORDER BY table_schema, table_name
\"\"\").fetchall()
for schema, table in tables:
    try:
        count = con.execute(f'SELECT COUNT(*) FROM {schema}.{table}').fetchone()[0]
        print(f'  {schema}.{table}: {count}')
    except:
        print(f'  {schema}.{table}: error')
con.close()
" 2>/dev/null || echo "  error: could not query tables")

  echo "duckdb_tables: |" >> "$OUTPUT"
  echo "$TABLES" >> "$OUTPUT"

  # Check for date spine (high row count per repo suggests date spine)
  DAILY_TABLE=$("$VENV_PYTHON" -c "
import duckdb
con = duckdb.connect('${DUCKDB_FILE}', read_only=True)
tables = con.execute(\"\"\"
  SELECT table_schema, table_name
  FROM information_schema.tables
  WHERE table_type = 'BASE TABLE'
    AND (table_name LIKE '%daily%' OR table_name LIKE '%activity%' OR table_name LIKE '%metrics%')
  ORDER BY table_schema, table_name
\"\"\").fetchall()
for schema, table in tables:
    print(f'{schema}.{table}')
con.close()
" 2>/dev/null || true)

  if [[ -n "$DAILY_TABLE" ]]; then
    for table in $DAILY_TABLE; do
      ROW_INFO=$("$VENV_PYTHON" -c "
import duckdb
con = duckdb.connect('${DUCKDB_FILE}', read_only=True)
try:
    # Try to find a repo column
    cols = con.execute(\"SELECT column_name FROM information_schema.columns WHERE table_schema || '.' || table_name = '${table}'\").fetchall()
    col_names = [c[0] for c in cols]
    repo_col = next((c for c in col_names if 'repo' in c.lower()), None)
    if repo_col:
        result = con.execute(f'SELECT {repo_col}, COUNT(*) as rows FROM ${table} GROUP BY {repo_col} ORDER BY {repo_col}').fetchall()
        for repo, count in result:
            print(f'    {repo}: {count} rows')
    else:
        count = con.execute(f'SELECT COUNT(*) FROM ${table}').fetchone()[0]
        print(f'    total: {count} rows')
except Exception as e:
    print(f'    error: {e}')
con.close()
" 2>/dev/null || echo "    error: could not query")

      echo "  ${table}:" >> "$OUTPUT"
      echo "duckdb_rows_per_repo_${table//\./_}: |" >> "$OUTPUT"
      echo "$ROW_INFO" >> "$OUTPUT"
    done

    # Date spine heuristic: >350 rows per repo suggests a date spine
    echo "date_spine_heuristic: |" >> "$OUTPUT"
    echo "  # >350 rows/repo = likely date spine, <100 = likely activity-only" >> "$OUTPUT"
  fi
elif [[ -n "$DUCKDB_FILE" ]]; then
  echo "duckdb_file: ${DUCKDB_FILE}" >> "$OUTPUT"
  echo "duckdb_inspection: skipped  # duckdb python module not available" >> "$OUTPUT"
fi

# --- 5. Pattern checks ---
# These are simple grep-based heuristics — the LLM judge does the real analysis

check_pattern() {
  local name="$1"
  local pattern="$2"
  local count
  count=$(grep -ril "$pattern" . --include='*.sql' 2>/dev/null | wc -l | tr -d ' ')
  if [[ "$count" -gt 0 ]]; then
    echo "${name}: true" >> "$OUTPUT"
  else
    echo "${name}: false" >> "$OUTPUT"
  fi
}

check_pattern "has_date_spine" "date_spine\|generate_series\|GENERATE_SERIES\|range.*timestamp"
check_pattern "uses_ref" "ref("
check_pattern "uses_source" "source("
check_pattern "has_gini" "gini"
check_pattern "has_bus_factor" "bus.factor\|bus_factor"
check_pattern "has_cohort" "cohort"
check_pattern "has_rolling_window" "OVER.*PRECEDING\|window\|rolling"

# --- 6. Run metadata ---
META_FILE="${LOGS_DIR}/${RUN_LABEL}.meta.json"
if [[ -f "$META_FILE" ]]; then
  echo "wall_time_seconds: $(jq -r '.wall_time_seconds // "unknown"' "$META_FILE")" >> "$OUTPUT"
fi

echo ""
echo "Pre-checks saved: ${OUTPUT}"
