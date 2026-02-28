#!/usr/bin/env bash
set -euo pipefail

# Creates isolated git worktrees for a challenge (3 models × N specs).
# Each worktree branches from the same seed commit with its spec variant.
#
# Usage: ./scripts/setup-worktrees.sh <challenge>
# Example: ./scripts/setup-worktrees.sh github-analytics

CHALLENGE="${1:?Usage: setup-worktrees.sh <challenge>}"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Resolve challenge directory (supports exact match or glob)
if [[ -d "${PROJECT_ROOT}/challenges/${CHALLENGE}" ]]; then
  CHALLENGE_DIR="${PROJECT_ROOT}/challenges/${CHALLENGE}"
else
  CHALLENGE_DIR=$(echo "${PROJECT_ROOT}/challenges/${CHALLENGE}"-*)
fi

if [[ ! -d "$CHALLENGE_DIR" ]]; then
  echo "Error: No challenge directory found matching ${CHALLENGE}"
  exit 1
fi

RUNS_DIR="${PROJECT_ROOT}/runs/${CHALLENGE}"
SEED_DIR="${RUNS_DIR}/seed"

MODELS=(haiku sonnet opus)

# Discover spec variants: SPEC-A.md, SPEC-B.md, etc.
SPECS=()
for spec_file in "${CHALLENGE_DIR}"/SPEC-*.md; do
  if [[ -f "$spec_file" ]]; then
    letter=$(basename "$spec_file" | sed 's/SPEC-\(.\)\.md/\1/' | tr '[:upper:]' '[:lower:]')
    SPECS+=("$letter")
  fi
done

if [[ ${#SPECS[@]} -eq 0 ]]; then
  echo "Error: No SPEC-*.md files found in ${CHALLENGE_DIR}"
  exit 1
fi

TOTAL=$(( ${#MODELS[@]} * ${#SPECS[@]} ))

echo "=== Setting up worktrees for challenge ${CHALLENGE} ==="
echo "Challenge: ${CHALLENGE_DIR}"
echo "Runs dir:  ${RUNS_DIR}"
echo "Specs:     ${SPECS[*]}"
echo "Worktrees: ${TOTAL}"
echo ""

# --- Clean up existing runs ---
if [[ -d "$RUNS_DIR" ]]; then
  echo "Cleaning up existing runs..."
  if [[ -d "$SEED_DIR/.git" ]]; then
    cd "$SEED_DIR"
    for spec in "${SPECS[@]}"; do
      for model in "${MODELS[@]}"; do
        worktree="${RUNS_DIR}/${model}-${spec}"
        if [[ -d "$worktree" ]]; then
          git worktree remove --force "$worktree" 2>/dev/null || true
        fi
      done
    done
  fi
  rm -rf "$RUNS_DIR"
fi

# --- Create seed repository ---
echo "Creating seed repository..."
mkdir -p "$SEED_DIR"
cd "$SEED_DIR"
git init --quiet

# Copy all seed files (but NOT spec files — those are added per-worktree)
if [[ -d "${CHALLENGE_DIR}/seed" ]]; then
  find "${CHALLENGE_DIR}/seed" -maxdepth 1 -type f -exec cp {} . \;
  find "${CHALLENGE_DIR}/seed" -maxdepth 1 -name '.*' -not -name '.' -not -name '..' -exec cp {} . \;
fi

git add -A
git commit --quiet -m "seed: challenge ${CHALLENGE}"
SEED_COMMIT=$(git rev-parse HEAD)

echo "Seed commit: ${SEED_COMMIT}"
echo ""

# --- Create worktrees ---
for spec in "${SPECS[@]}"; do
  SPEC_UPPER=$(echo "$spec" | tr '[:lower:]' '[:upper:]')
  SPEC_FILE="${CHALLENGE_DIR}/SPEC-${SPEC_UPPER}.md"

  for model in "${MODELS[@]}"; do
    branch="${model}-${spec}"
    worktree="${RUNS_DIR}/${branch}"

    echo "  Creating: ${branch}"
    git branch "$branch"
    git worktree add --quiet "$worktree" "$branch"

    cd "$worktree"
    cp "$SPEC_FILE" ./SPEC.md
    git add SPEC.md
    git commit --quiet -m "spec ${spec}: add SPEC.md"
    cd "$SEED_DIR"
  done
done

echo ""
echo "=== Setup complete ==="
echo ""
echo "Worktrees created:"
for spec in "${SPECS[@]}"; do
  echo "  Spec ${spec}:"
  for model in "${MODELS[@]}"; do
    echo "    ${RUNS_DIR}/${model}-${spec}/"
  done
done
echo ""
echo "Seed commit: ${SEED_COMMIT}"
echo "All worktrees branch from this commit."
echo ""
echo "Next: ./scripts/run-matrix.sh ${CHALLENGE}"
