#!/usr/bin/env bash
# Usage: scripts/scaling.sh OUT.csv FILE.cnf ...
# Sweeps DEPTHS against CORES, REPS times each; depth "seq" is the sequential solver, run on one core.
set -euo pipefail
cd "$(dirname "$0")/.."

out=$1; shift
DEPTHS=${DEPTHS:-"seq 2 4 6 8"}
CORES=${CORES:-"1 2 4 8 12"}
REPS=${REPS:-3}
TIMEOUT=${TIMEOUT:-300}

stack build >/dev/null 2>&1 || { echo "stack build failed" >&2; exit 1; }
BIN=$(stack path --local-install-root)/bin/pdpll
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$(dirname "$out")"
[ -f "$out" ] || echo "file,depth,cores,rep,answer,solve_s,elapsed_s,max_residency_bytes,sparks,converted,overflowed,dud,gcd,fizzled" > "$out"

for f in "$@"; do
  for d in $DEPTHS; do
    if [ "$d" = seq ]; then mode=seq; cores=1; else mode="par $d"; cores=$CORES; fi
    for n in $cores; do
      for r in $(seq "$REPS"); do
        "$BIN" $mode --timeout "$TIMEOUT" "$f" +RTS -N"$n" -s -RTS >"$tmp/out" 2>"$tmp/rts" || true
        row=$(awk '
          /^s /                    { answer = $2 }
          /^c solve time/          { solve = $4 }
          /Total +time/            { match($0, /[0-9.]+s elapsed/); elapsed = substr($0, RSTART, RLENGTH - 9) }
          /bytes maximum residency/ { gsub(",", "", $1); resid = $1 }
          /SPARKS:/                { gsub(/[^0-9]+/, " "); sparks = $1 "," $2 "," $3 "," $4 "," $5 "," $6 }
          END { print answer "," solve "," elapsed "," resid "," sparks }' "$tmp/out" "$tmp/rts")
        echo "$f,$d,$n,$r,$row" | tee -a "$out"
      done
    done
  done
done
