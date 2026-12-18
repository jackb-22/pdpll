#!/usr/bin/env bash
# Usage: scripts/check-random.sh COUNT [K N M]  (MODE, default "par 4", selects the solver)
# Checks COUNT seeded formulas (seeds 1..COUNT; default 3-SAT, 50 variables, 213 clauses) against MiniSat.
set -euo pipefail
cd "$(dirname "$0")/.."

[ $# -eq 1 ] || [ $# -eq 4 ] || { sed -n '2s/^# //p' "$0" >&2; exit 2; }
count=$1; k=${2:-3}; n=${3:-50}; m=${4:-213}
[ -n "${BIN:-}" ] || { stack build >/dev/null || exit 1; BIN=$(stack path --local-install-root)/bin/pdpll; }
export BIN
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

for s in $(seq "$count"); do "$(dirname "$BIN")/gencnf" "$k" "$n" "$m" "$s" > "$tmp/r$s.cnf"; done
scripts/check-answers.sh "${MODE:-par 4}" "$tmp"/r*.cnf
