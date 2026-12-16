# pdpll: Parallel DPLL SAT Solver in Haskell

Jack Bhalla (JSB2302). Parallel Functional Programming, Fall 2026.

The proposal was written jointly with Jenny Pan (JP3956). By mutual agreement each of us now carries it out independently; the work in this repository is mine alone.

See [`docs/proposal.pdf`](docs/proposal.pdf) and [`docs/feedback.md`](docs/feedback.md).

## Layout

```
stack.yaml            resolver lts-24.57 (GHC 9.10.3)
package.yaml          library, executables pdpll + gencnf, test suite
app/Main.hs           solver command-line interface
gen/GenCNF.hs         random CNF generator command-line interface
src/SAT/Types.hs      Lit, Clause, CNF, Assignment, Result
src/SAT/DIMACS.hs     DIMACS parsing and rendering
src/SAT/DPLL.hs       sequential DPLL
src/SAT/Parallel.hs   cube splitting and parallel solving
src/SAT/Verify.hs     model checking and brute-force reference
src/SAT/Generate.hs   seeded random k-SAT
test/Spec.hs          test suite
scripts/              fetch-satlib.sh, check-answers.sh, scaling.sh
data/edge/            edge-case and malformed inputs
docs/                 proposal and feedback
```

## Build

```sh
stack build
stack test
stack exec pdpll -- FILE.cnf +RTS -N4 -s
```

## Data

```sh
scripts/fetch-satlib.sh
```
