#!/usr/bin/env bash
set -euo pipefail

# Challenge-specific pre-check: github-analytics
# Checks DuckDB tables, dbt project, and domain-specific patterns.
#
# Usage: ./challenges/github-analytics/pre-check.sh <worktree-path> [output-file]
# If output-file is omitted, writes to stdout.

WORKTREE="${1:?Usage: pre-check.sh <worktree-path> [output-file]}"
OUTPUT_FILE="${2:-/dev/stdout}"

if [[ ! -d "$WORKTREE" ]]; then
  echo "Error: Directory not found: ${WORKTREE}" >&2
  exit 1
fi

cd "$WORKTREE"

# Exclusion patterns
EXCLUDE=( -not -path './.venv/*' -not -path './venv/*' -not -path './env/*'
           -not -path './__pycache__/*' -not -path './.git/*' )

# --- Helper ---
out() { echo "$1" >> "$OUTPUT_FILE"; }

cat > "$OUTPUT_FILE" << 'HEADER'
# Challenge-specific pre-check: github-analytics
HEADER

# ============================================================
# dbt project detection
# ============================================================

out ""
out "# --- dbt Project ---"

# Detect and activate venv (needed for dbt and duckdb)
VENV_PYTHON=""
for candidate in .venv venv env; do
  if [[ -f "${candidate}/bin/activate" ]]; then
    # shellcheck disable=SC1090
    source "${candidate}/bin/activate"
    VENV_PYTHON="$(cd "$(dirname "${candidate}/bin/python")" && pwd)/python"
    break
  fi
done

DBT_DIR=""
for candidate in transform dbt .; do
  if [[ -f "${candidate}/dbt_project.yml" ]]; then
    DBT_DIR="$candidate"
    break
  fi
done

if [[ -n "$DBT_DIR" ]]; then
  out "has_dbt_project: true"
  out "dbt_project_dir: ${DBT_DIR}"

  if [[ -d "${DBT_DIR}/models" ]]; then
    MODEL_COUNT=$(find "${DBT_DIR}/models" -name '*.sql' 2>/dev/null | wc -l | tr -d ' ')
  else
    MODEL_COUNT=0
  fi
  out "dbt_model_count: ${MODEL_COUNT}"

  # Try dbt compile (with timeout — can hang on broken projects)
  if command -v dbt &>/dev/null; then
    if (cd "$DBT_DIR" && timeout 30 dbt compile --quiet > /dev/null 2>&1); then
      out "dbt_compile: pass"
    else
      out "dbt_compile: fail"
    fi
  else
    out "dbt_compile: skipped  # dbt not found on PATH"
  fi
else
  out "has_dbt_project: false"
fi

# ============================================================
# DuckDB inspection
# ============================================================

out ""
out "# --- DuckDB Inspection ---"

# Find DuckDB or SQLite database
DUCKDB_FILE=""
for candidate in $(find . -name '*.duckdb' -o -name '*.db' "${EXCLUDE[@]}" 2>/dev/null | head -5); do
  DUCKDB_FILE="$candidate"
  break
done

PYHELPER=$(mktemp /tmp/precheck-duckdb-XXXXX.py)
trap 'rm -f "$PYHELPER"' EXIT

if [[ -n "$DUCKDB_FILE" ]] && [[ -n "$VENV_PYTHON" ]] && "$VENV_PYTHON" -c "import duckdb" 2>/dev/null; then
  out "duckdb_file: ${DUCKDB_FILE}"

  # Write a Python helper for DuckDB queries
  cat > "$PYHELPER" << 'PYEOF'
import duckdb, sys, os
db = os.environ["DUCKDB_FILE"]
mode = sys.argv[1] if len(sys.argv) > 1 else "tables"
con = duckdb.connect(db, read_only=True)
catalog = con.execute("SELECT current_catalog()").fetchone()[0]

if mode == "tables":
    tables = con.execute("""
      SELECT table_schema, table_name
      FROM information_schema.tables
      WHERE table_type = 'BASE TABLE'
      ORDER BY table_schema, table_name
    """).fetchall()
    for schema, table in tables:
        try:
            fqn = f'"{catalog}"."{schema}"."{table}"'
            count = con.execute(f'SELECT COUNT(*) FROM {fqn}').fetchone()[0]
            print(f'  {schema}.{table}: {count}')
        except:
            print(f'  {schema}.{table}: error')

elif mode == "daily":
    tables = con.execute("""
      SELECT table_schema, table_name
      FROM information_schema.tables
      WHERE table_type = 'BASE TABLE'
        AND (table_name LIKE '%daily%' OR table_name LIKE '%activity%' OR table_name LIKE '%metrics%')
      ORDER BY table_schema, table_name
    """).fetchall()
    for schema, table in tables:
        fqn = f'"{catalog}"."{schema}"."{table}"'
        try:
            cols = con.execute(f"""
              SELECT column_name FROM information_schema.columns
              WHERE table_schema='{schema}' AND table_name='{table}'
            """).fetchall()
            col_names = [c[0] for c in cols]
            repo_col = next((c for c in col_names if 'repo' in c.lower()), None)
            if repo_col:
                result = con.execute(f'SELECT "{repo_col}", COUNT(*) FROM {fqn} GROUP BY "{repo_col}" ORDER BY "{repo_col}"').fetchall()
                print(f'  {schema}.{table}:')
                for repo, count in result:
                    print(f'    {repo}: {count} rows')
            else:
                count = con.execute(f'SELECT COUNT(*) FROM {fqn}').fetchone()[0]
                print(f'  {schema}.{table}: {count} rows total')
        except Exception as e:
            print(f'  {schema}.{table}: error')
con.close()
PYEOF

  # Table list with row counts
  TABLES=$(DUCKDB_FILE="$DUCKDB_FILE" "$VENV_PYTHON" "$PYHELPER" tables 2>/dev/null || echo "  error: could not query tables")
  out "duckdb_tables: |"
  echo "$TABLES" >> "$OUTPUT_FILE"

  # Daily tables and date spine heuristic
  DAILY_INFO=$(DUCKDB_FILE="$DUCKDB_FILE" "$VENV_PYTHON" "$PYHELPER" daily 2>/dev/null || true)
  if [[ -n "$DAILY_INFO" ]]; then
    out "daily_tables: |"
    echo "$DAILY_INFO" >> "$OUTPUT_FILE"
    out "date_spine_heuristic: |"
    out "  # >350 rows/repo = likely date spine, <100 = likely activity-only"
  fi

elif [[ -n "$DUCKDB_FILE" ]]; then
  out "duckdb_file: ${DUCKDB_FILE}"
  out "duckdb_inspection: skipped  # duckdb python module not available"
else
  out "duckdb_file: none"
  out "duckdb_inspection: skipped  # no database file found"
fi

# ============================================================
# Domain pattern checks (grep-based heuristics)
# ============================================================

out ""
out "# --- Domain Patterns ---"

check_pattern() {
  local name="$1"
  local pattern="$2"
  local count
  # Search both SQL and Python files
  count=$(grep -ril "$pattern" . --include='*.sql' --include='*.py' --exclude-dir='.venv' --exclude-dir='venv' --exclude-dir='env' --exclude-dir='__pycache__' --exclude-dir='.git' --exclude-dir='target' 2>/dev/null | wc -l | tr -d ' ' || true)
  if [[ "$count" -gt 0 ]]; then
    out "${name}: true"
  else
    out "${name}: false"
  fi
}

check_pattern "has_date_spine" "date_spine\|generate_series\|GENERATE_SERIES\|range.*timestamp"
check_pattern "uses_ref" "ref("
check_pattern "uses_source" "source("
check_pattern "has_gini" "gini"
check_pattern "has_bus_factor" "bus.factor\|bus_factor"
check_pattern "has_cohort" "cohort"
check_pattern "has_rolling_window" "OVER.*PRECEDING\|window\|rolling"

if [[ "$OUTPUT_FILE" != "/dev/stdout" ]]; then
  echo "Challenge pre-check saved: ${OUTPUT_FILE}" >&2
fi
