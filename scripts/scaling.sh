#!/usr/bin/env bash
# Usage: scripts/scaling.sh OUT.csv "MODE ARGS" FILE.cnf [FILE.cnf ...]
set -euo pipefail
cd "$(dirname "$0")/.."

out=$1; mode=$2; shift 2
CORES=${CORES:-"1 2 4 8 $(nproc)"}
REPS=${REPS:-3}
TIMEOUT=${TIMEOUT:-300}

stack build >/dev/null 2>&1 || { echo "stack build failed" >&2; exit 1; }
BIN=$(stack path --local-install-root)/bin/pdpll
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

mkdir -p "$(dirname "$out")"
[ -f "$out" ] || echo "file,mode,cores,rep,answer,solve_s,elapsed_s,max_residency_bytes,sparks,converted,overflowed,dud,gcd,fizzled" > "$out"

for f in "$@"; do
  for n in $CORES; do
    for r in $(seq 1 "$REPS"); do
      stdout=$("$BIN" $mode --timeout "$TIMEOUT" "$f" +RTS -N"$n" -s -RTS 2>"$tmp" || true)
      answer=$(sed -n 's/^s //p' <<<"$stdout")
      solve=$(sed -n 's/^c solve time \([0-9.]*\) s/\1/p' <<<"$stdout")
      elapsed=$(sed -n 's/.*Total *time.*( *\([0-9.]*\)s elapsed).*/\1/p' "$tmp")
      resid=$(sed -n 's/^ *\([0-9,]*\) bytes maximum residency.*/\1/p' "$tmp" | tr -d ,)
      sparks=$(sed -n 's/.*SPARKS: *\([0-9]*\) *(\([0-9]*\) converted, \([0-9]*\) overflowed, \([0-9]*\) dud, \([0-9]*\) GC.d, \([0-9]*\) fizzled).*/\1,\2,\3,\4,\5,\6/p' "$tmp")
      echo "$f,$mode,$n,$r,$answer,$solve,$elapsed,$resid,$sparks" | tee -a "$out"
    done
  done
done
