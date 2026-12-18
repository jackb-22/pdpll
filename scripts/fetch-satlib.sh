#!/usr/bin/env bash
# Usage: scripts/fetch-satlib.sh [set ...]
set -euo pipefail
cd "$(dirname "$0")/.."

BASE=https://www.cs.ubc.ca/~hoos/SATLIB/Benchmarks/SAT/RND3SAT
SETS=("$@")
[ ${#SETS[@]} -eq 0 ] && SETS=(uf20-91 uf50-218 uuf50-218 uf75-325 uuf75-325 uf100-430 uuf100-430)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

for s in "${SETS[@]}"; do
  dir=data/satlib/$s
  if [ -d "$dir" ]; then echo "have $dir"; continue; fi
  echo "fetching $s"
  mkdir "$tmp/raw" "$tmp/$s"  # the set appears in place only once whole
  curl -fsSL "$BASE/$s.tar.gz" | tar -xz -C "$tmp/raw"
  find "$tmp/raw" -name '*.cnf' -exec mv {} "$tmp/$s" \;
  mkdir -p data/satlib
  mv "$tmp/$s" "$dir"
  rm -rf "$tmp/raw"
  echo "  $(ls "$dir"/*.cnf | wc -l) files"
done
