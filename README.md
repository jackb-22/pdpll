# pdpll

A parallel DPLL satisfiability solver in Haskell. The search is Zhang and Stickel's Figure 1 on immutable clause lists. For parallelism the formula is split, after the manner of cube and conquer, to a fixed number of decisions. Each cube is solved by ordinary DPLL in a spark, and the first model in cube order is returned. Sparks not yet begun when it arrives are collected unevaluated, as the feedback on the proposal asked (`docs/feedback.md`).

Jack Bhalla (JSB2302), Parallel Functional Programming, Columbia, Fall 2026. The proposal (`docs/proposal.pdf`) was written with Jenny Pan (JP3956). By agreement each of us now carries it out alone.

The report, which tells how the solver was built and measured, is [docs/pdpll-report.pdf](docs/pdpll-report.pdf).

## Use

Building needs Stack, which fetches GHC 9.10.3. The scripts also want `curl`, `minisat` and `uv`.

    stack build
    stack test
    stack exec pdpll -- par 8 --timeout 60 FILE.cnf +RTS -N6 -s

The mode is `seq`, or `par DEPTH`, which splits to DEPTH decisions and so makes at most 2^DEPTH sparks. The cubes are made one after another before any spark runs, so deeper splitting pays only to about depth ten: in a single run at -N6, uuf100-01 took 3.6 s at depth 8, 4.8 s at 14 and 8.6 s at 16.

Input is DIMACS CNF, the SATLIB `%` trailer included. Output follows the SAT competition: `s SATISFIABLE` with a `v` line holding the model and exit status 10; `s UNSATISFIABLE` and 20; `s UNKNOWN` and 0 when the timeout expires, for a timeout is never taken as unsatisfiable. Each model is checked against the formula before it is printed. Malformed or unreadable input is refused with a message and status 1.

`gencnf K N M SEED` writes a seeded random K-SAT formula of N variables and M clauses.

## Results

SATLIB uf100-430 and uuf100-430, instances 01 to 08 of each. Median of three runs, summed over the instances. Intel i7-10810U, a 15 W part of six cores and two threads each, under Arch Linux and GHC 9.10.3.

    set       sequential   par 8, -N1   par 8, -N6   par 8, -N12   best speedup
    uf100       38.8 s       39.8 s       17.6 s       18.2 s      2.20x at -N6
    uuf100      42.3 s       42.7 s       15.6 s       13.9 s      3.04x at -N12

The report draws on a later sweep of every thread count and takes its speedups against par 8 at -N1, which gives 2.07x for uf100 and 3.01x for uuf100 at -N12.

Speedup against cores at each depth is in `results/speedup.png`, time against depth in `results/depth.png`, and memory in `results/memory.png`.

Against par 8 at -N1, Amdahl's law puts the parallel fraction of the unsatisfiable runs at 0.89 on two cores and 0.74 to 0.76 from four to twelve. A serial fraction would hold steady. The fall from two to four is most likely the cores slowing as more of them draw on the package's power, and past six the added threads share cores and buy little. Garbage collection is not the cause: on uuf100-01 at par 8, a 64 MiB allocation area (`-A64m`) cut collection time by nearly nine tenths at -N4 and -N8 and left elapsed time within four per cent.

The satisfiable speedup is the lower for two reasons. `asum` must wait on every earlier cube before it may return a later model: with a clock on each cube of uf100-04, at par 6 and -N8, a model was in hand at 7.6 s and returned at 12.5 s. The threads also search cubes beyond the answer, so that the set allocates 148 GB at -N12 against 105 GB at -N1, where the unsatisfiable set holds to 111 GB. In the ThreadScope traces, uf100-02 and uuf100-01 at par 6 and -N8, all eight HECs stay busy on the unsatisfiable instance to 2.9 s of 3.1 (`results/ts-unsat.png`). On the satisfiable, six fall idle between 0.85 and 1.05 s for want of cubes while two run on to 1.4 s, one of them on the only cube that holds a model (`results/ts-sat.png`). At depth 8 and -N12, 684 of 1735 sparks on the satisfiable set had not begun when the model arrived and were collected unrun (`results/sparks.png`).

The sequential solver was profiled before parallelism was measured. Assigning literals one at a time took two thirds of its time. Propagating all units in one pass cut the sequential time on the sixteen instances above from 185 s to 81 s, and the allocation from 589 GB to 216 GB (`results/seq-before.csv`, `results/seq-after.csv`).

Raw rows are in `results/*.csv`, beside the plots and traces. To reproduce them, move the committed CSVs aside first, for `scaling.sh` will not overwrite:

    scripts/fetch-satlib.sh
    scripts/check-answers.sh "par 6" data/satlib/uf50-218/*.cnf data/edge/*.cnf
    scripts/check-random.sh 20
    scripts/scaling.sh results/uf100.csv data/satlib/uf100-430/uf100-0[1-8].cnf
    scripts/scaling.sh results/uuf100.csv data/satlib/uuf100-430/uuf100-0[1-8].cnf
    uv run --with matplotlib python scripts/plots.py
    stack exec pdpll -- par 6 data/satlib/uuf100-430/uuf100-01.cnf +RTS -N8 -l
    threadscope pdpll.eventlog

`fetch-satlib.sh` puts the benchmarks in `data/satlib/`, which git ignores. `check-answers.sh` holds each answer against MiniSat's and each model against its clauses. `check-random.sh` does the same for seeded random formulas. `scaling.sh` takes `DEPTHS`, `CORES`, `REPS` and `BIN` from the environment. The sequential rows before and after came from `DEPTHS=seq CORES=1`, with `BIN` a build of 6abd0fb and then of the present solver.

## Layout

The solver is in `src/SAT/`: `Types`, `DIMACS`, `DPLL`, `Parallel`, `Verify` for model checking and exhaustive search, and `Generate`. The bounded model checking example is in `src/BMC/`. The executables `pdpll`, `gencnf`, `arbiter` and `clock` are in `app/`, `gen/`, `bmc/` and `clock/`; the tests in `test/`, their degenerate and malformed inputs in `data/edge/`, the experiments in `scripts/` and their output in `results/`. The code is under the BSD 3-Clause license (`LICENSE`).

## Tests

`stack test` holds the parser and printer to each other, the sequential solver to exhaustive enumeration, the parallel solver to the sequential at depths 0 to 4, every model to its formula, and each file in `data/edge/` to the outcome named on its first line, under exhaustive search and both solvers. It also holds the arbiter to its bound.

## Bounded model checking

`arbiter (arbiter | sticky) CYCLES` unrolls a two-client arbiter into CNF after Biere et al. and seeks a cycle in which both clients hold the grant, replaying any model on the circuit to confirm it. The arbiter shows no double grant within twelve cycles. `sticky`, which lets client 1 keep its grant while it asks, yields one at the second cycle. An unsatisfiable unrolling proves absence within the bound and no further.

## References

Zhang and Stickel. Implementing the Davis-Putnam method. Journal of Automated Reasoning 24, 2000.

Heule, Kullmann, Wieringa and Biere. Cube and conquer. HVC 2011, LNCS 7261, 2012.

Biere, Cimatti, Clarke and Zhu. Symbolic model checking without BDDs. TACAS 1999, LNCS 1579.

Hoos and Stützle. SATLIB. https://www.cs.ubc.ca/~hoos/SATLIB/
