#!/usr/bin/env bash
# Usage: scripts/fetch-satlib.sh [set ...]
set -euo pipefail
cd "$(dirname "$0")/.."

BASE=https://www.cs.ubc.ca/~hoos/SATLIB/Benchmarks/SAT/RND3SAT
SETS=("$@")
[ ${#SETS[@]} -eq 0 ] && SETS=(uf20-91 uf50-218 uuf50-218 uf75-325 uuf75-325 uf100-430 uuf100-430)

for s in "${SETS[@]}"; do
  dir=data/satlib/$s
  if [ -d "$dir" ]; then echo "have $dir"; continue; fi
  mkdir -p "$dir"
  echo "fetching $s"
  curl -fsSL "$BASE/$s.tar.gz" | tar -xz -C "$dir"
  find "$dir" -mindepth 2 -name '*.cnf' -exec mv -t "$dir" {} +
  find "$dir" -mindepth 1 -type d -empty -delete
  echo "  $(ls "$dir"/*.cnf | wc -l) files"
done
