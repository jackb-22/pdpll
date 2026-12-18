#!/usr/bin/env bash
# Usage: scripts/scaling.sh OUT.csv FILE.cnf ...  (BIN names a prebuilt pdpll; OUT must not exist)
# Sweeps DEPTHS against CORES, REPS times each; depth "seq" is the sequential solver, run on one core.
set -euo pipefail
cd "$(dirname "$0")/.."

[ $# -ge 2 ] || { sed -n '2s/^# //p' "$0" >&2; exit 2; }
out=$1; shift
[ ! -e "$out" ] || { echo "$out exists" >&2; exit 1; }
DEPTHS=${DEPTHS:-"seq 2 4 6 8"}
CORES=${CORES:-"1 2 4 6 8 $(nproc)"}
REPS=${REPS:-3}
TIMEOUT=${TIMEOUT:-300}

if [ -z "${BIN:-}" ]; then
  stack build >/dev/null || { echo "stack build failed" >&2; exit 1; }
  BIN=$(stack path --local-install-root)/bin/pdpll
fi
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$(dirname "$out")"
echo "file,depth,cores,rep,answer,solve_s,elapsed_s,cpu_s,mut_s,gc_s,alloc_bytes,max_residency_bytes,memory_mib,sparks,sparks_converted,sparks_overflowed,sparks_dud,sparks_gcd,sparks_fizzled" > "$out"

for f in "$@"; do
  for d in $DEPTHS; do
    if [ "$d" = seq ]; then mode=seq; cores=1; else mode="par $d"; cores=$CORES; fi
    for n in $cores; do
      for r in $(seq "$REPS"); do
        code=0
        "$BIN" $mode --timeout "$TIMEOUT" "$f" +RTS -N"$n" -s -RTS >"$tmp/out" 2>"$tmp/rts" || code=$?
        case $code in 0|10|20) ;; *) echo "$f: $mode -N$n exited $code" >&2 ;; esac
        row=$(awk '
          BEGIN                    { answer = "ERROR"; sparks = ",,,,," }
          /^s /                    { answer = $2 }
          /^c solve time/          { solve = $4 }
          /bytes allocated/        { gsub(",", "", $1); alloc = $1 }
          /bytes maximum residency/ { gsub(",", "", $1); resid = $1 }
          /MiB total memory/       { mem = $1 }
          /^ +MUT +time/           { mut = $3 + 0 }
          /^ +GC +time/            { gc = $3 + 0 }
          /^ +Total +time/         { cpu = $3 + 0; match($0, /[0-9.]+s elapsed/); elapsed = substr($0, RSTART, RLENGTH - 9) }
          /SPARKS:/                { gsub(/[^0-9]+/, " "); sparks = $1 "," $2 "," $3 "," $4 "," $5 "," $6 }
          END { print answer "," solve "," elapsed "," cpu "," mut "," gc "," alloc "," resid "," mem "," sparks }' "$tmp/out" "$tmp/rts")
        echo "$f,$d,$n,$r,$row" | tee -a "$out"
      done
    done
  done
done
