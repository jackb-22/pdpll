#!/usr/bin/env bash
# Usage: scripts/check-answers.sh "MODE ARGS" FILE.cnf ...  (BIN names a prebuilt pdpll)
# Compares each verdict with MiniSat's and each model with the clauses; malformed-* files must be refused.
set -uo pipefail
cd "$(dirname "$0")/.."

[ $# -ge 2 ] || { sed -n '2s/^# //p' "$0" >&2; exit 2; }
mode=$1; shift
if [ -z "${BIN:-}" ]; then
  stack build >/dev/null || { echo "stack build failed" >&2; exit 1; }
  BIN=$(stack path --local-install-root)/bin/pdpll
fi
TIMEOUT=${TIMEOUT:-60}
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

holds() {  # every clause of $1 has a literal true under the v lines of $tmp
  awk 'FNR == NR { if ($1 == "v") for (i = 2; i <= NF; i++) m[$i] = 1; next }
       { sub(/\r$/, "") }
       /^%/ { exit }
       /^[cp]/ || !NF { next }
       { for (i = 1; i <= NF; i++) if ($i == 0) { if (!ok) bad = 1; ok = 0 } else if (m[$i]) ok = 1 }
       END { exit bad }' "$tmp" "$1"
}

pass=0; fail=0; unknown=0; unchecked=0
for f in "$@"; do
  case $(basename "$f") in
    malformed-*)
      "$BIN" $mode "$f" >"$tmp" 2>/dev/null; code=$?
      if [ "$code" -eq 1 ] && ! grep -q '^s ' "$tmp"; then pass=$((pass+1))
      else fail=$((fail+1)); echo "ACCEPTED $f"; fi
      continue ;;
  esac
  sed '/^%/,$d' "$f" | timeout "$TIMEOUT" minisat >/dev/null 2>&1; code=$?
  case $code in 10) want=SATISFIABLE ;; 20) want=UNSATISFIABLE ;; *) want= ;; esac
  "$BIN" $mode --timeout "$TIMEOUT" "$f" +RTS -N -RTS >"$tmp" 2>/dev/null
  got=$(sed -n 's/^s //p' "$tmp")
  if [ -z "$got" ]; then fail=$((fail+1)); echo "NO ANSWER $f"
  elif [ "$got" = UNKNOWN ]; then unknown=$((unknown+1)); echo "UNKNOWN $f"
  elif [ "$got" = SATISFIABLE ] && ! holds "$f"; then fail=$((fail+1)); echo "BAD MODEL $f"
  elif [ "$got" = "$want" ] || { [ -z "$want" ] && [ "$got" = SATISFIABLE ]; }; then pass=$((pass+1))
  elif [ -z "$want" ]; then unchecked=$((unchecked+1)); echo "UNCHECKED $f"
  else fail=$((fail+1)); echo "MISMATCH $f: expected $want, got $got"
  fi
done
echo "pass=$pass fail=$fail unknown=$unknown unchecked=$unchecked"
[ "$fail" -eq 0 ]
