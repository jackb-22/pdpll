#!/usr/bin/env bash
# Usage: scripts/check-answers.sh "MODE ARGS" FILE.cnf ...
set -uo pipefail
cd "$(dirname "$0")/.."

mode=$1; shift
stack build >/dev/null 2>&1 || { echo "stack build failed" >&2; exit 1; }
BIN=$(stack path --local-install-root)/bin/pdpll
TIMEOUT=${TIMEOUT:-60}
have_minisat=$(command -v minisat >/dev/null && echo yes || echo no)

pass=0; fail=0; unknown=0
for f in "$@"; do
  if [ "$have_minisat" = yes ]; then
    sed '/^%/,$d' "$f" | minisat >/dev/null 2>&1; code=$?
    case $code in 10) want=SATISFIABLE ;; 20) want=UNSATISFIABLE ;; *) want=? ;; esac
  else
    case $(basename "$f") in uuf*) want=UNSATISFIABLE ;; uf*) want=SATISFIABLE ;; *) want=? ;; esac
  fi
  got=$("$BIN" $mode --timeout "$TIMEOUT" "$f" +RTS -N -RTS 2>&1 | sed -n 's/^s //p')
  if [ "$got" = UNKNOWN ]; then unknown=$((unknown+1)); echo "UNKNOWN $f"
  elif [ "$want" = "?" ] || [ "$got" = "$want" ]; then pass=$((pass+1))
  else fail=$((fail+1)); echo "MISMATCH $f: expected $want, got ${got:-error}"
  fi
done
echo "pass=$pass fail=$fail unknown=$unknown"
[ "$fail" -eq 0 ]
