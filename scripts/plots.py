"""Draw the scaling plots from results/uf100.csv and results/uuf100.csv, and tabulate them.

If results/seq-before.csv and results/seq-after.csv exist (scaling.sh with DEPTHS=seq CORES=1, run
with an older and the current binary), a before/after table of the sequential solver is added.

Usage: uv run --with matplotlib python scripts/plots.py
"""
import csv
from collections import defaultdict
from math import exp, log
from pathlib import Path
from statistics import median

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt

RES = Path(__file__).resolve().parent.parent / "results"
SETS = [("uf100", "SAT"), ("uuf100", "UNSAT")]
DEPTHS = [2, 4, 6, 8]
PHYSICAL = 6
OUTCOMES = ["sparks_converted", "sparks_gcd", "sparks_fizzled", "sparks_dud", "sparks_overflowed"]


def load(name):  # rows keyed by instance, depth and cores; failed runs and timeouts dropped
    runs = defaultdict(list)
    with open(RES / f"{name}.csv") as f:
        for r in csv.DictReader(f):
            if r["answer"] in ("SATISFIABLE", "UNSATISFIABLE"):
                runs[r["file"], r["depth"], int(r["cores"])].append(r)
    return runs


def med(rs, col):
    return median(float(r[col]) for r in rs)


def total(runs, depth, cores, col="elapsed_s"):  # summed over instances, median over repetitions
    return sum(med(rs, col) for (f, d, n), rs in runs.items() if (d, n) == (depth, cores))


def peak(runs, depth, cores):  # total memory in use, largest over instances
    return max(med(rs, "memory_mib") for (f, d, n), rs in runs.items() if (d, n) == (depth, cores))


def geomean(runs, depth, cores):  # of the per-instance speedups over sequential
    xs = [med(runs[f, "seq", 1], "elapsed_s") / med(rs, "elapsed_s")
          for (f, d, n), rs in runs.items() if (d, n) == (depth, cores) and (f, "seq", 1) in runs]
    return exp(sum(map(log, xs)) / len(xs))


def amdahl(runs, depth, cores):  # p from S = 1 / ((1 - p) + p / N), against the same depth at -N1
    s = total(runs, depth, 1) / total(runs, depth, cores)
    return (1 - 1 / s) / (1 - 1 / cores)


def style(ax, xlabel, ylabel):
    ax.set_xlabel(xlabel)
    ax.set_ylabel(ylabel)
    ax.grid(True, color="0.6", linewidth=0.6)
    ax.spines["top"].set_visible(False)
    ax.spines["right"].set_visible(False)


data = {name: load(name) for name, _ in SETS}
cores = sorted({n for (_, d, n) in data["uf100"] if d != "seq"})
top = max(cores)


def title(ax, name, label):
    count = len({f for (f, _, _) in data[name]})
    ax.set_title(f"{name} ({label}), {count} instances", fontsize=9)


fig, axes = plt.subplots(1, 2, figsize=(9, 3.6))
for ax, (name, label) in zip(axes, SETS):
    seq = total(data[name], "seq", 1)
    ax.plot([0, top], [0, top], color="0.5", linestyle="--", linewidth=1.2, label="ideal")
    if PHYSICAL < top:
        ax.axvline(PHYSICAL, color="0.5", linestyle=":", linewidth=1.2, label=f"{PHYSICAL} cores")
    for d in DEPTHS:
        ax.plot(cores, [seq / total(data[name], str(d), n) for n in cores], marker="o", markersize=4, label=f"depth {d}")
    style(ax, "Cores (-N)", "Speedup over sequential")
    title(ax, name, label)
    ax.legend(fontsize=7)
fig.tight_layout()
fig.savefig(RES / "speedup.png", dpi=200)

fig, axes = plt.subplots(1, 2, figsize=(9, 3.6))
for ax, (name, label) in zip(axes, SETS):
    for n in [n for n in (1, 6, 8) if n in cores]:
        ax.plot(DEPTHS, [total(data[name], str(d), n) for d in DEPTHS], marker="o", markersize=4, label=f"-N{n}")
    ax.axhline(total(data[name], "seq", 1), color="0.5", linestyle="--", linewidth=1.2, label="sequential")
    style(ax, "Depth", "Elapsed time (s), summed")
    title(ax, name, label)
    ax.legend(fontsize=7)
fig.tight_layout()
fig.savefig(RES / "depth.png", dpi=200)

fig, axes = plt.subplots(1, 2, figsize=(9, 3.6))
for ax, (name, label) in zip(axes, SETS):
    for n in [n for n in (1, 8) if n in cores]:
        ax.plot(DEPTHS, [peak(data[name], str(d), n) for d in DEPTHS], marker="o", markersize=4, label=f"-N{n}")
    ax.axhline(peak(data[name], "seq", 1), color="0.5", linestyle="--", linewidth=1.2, label="sequential")
    style(ax, "Depth", "Total memory in use (MiB), largest")
    title(ax, name, label)
    ax.legend(fontsize=7)
fig.tight_layout()
fig.savefig(RES / "memory.png", dpi=200)

fig, axes = plt.subplots(1, 2, figsize=(9, 3.6))
for ax, (name, label) in zip(axes, SETS):
    bottom = [0] * len(DEPTHS)
    for o in OUTCOMES:
        h = [total(data[name], str(d), top, o) for d in DEPTHS]
        ax.bar([str(d) for d in DEPTHS], h, bottom=bottom, label="GC'd" if o == "sparks_gcd" else o[7:])
        bottom = [b + x for b, x in zip(bottom, h)]
    style(ax, "Depth", f"Sparks at -N{top}: instance medians, summed")
    title(ax, name, label)
    ax.legend(fontsize=7)
fig.tight_layout()
fig.savefig(RES / "sparks.png", dpi=200)

for name, label in SETS:
    runs = data[name]
    seq = total(runs, "seq", 1)
    print(f"{name} ({label}): sequential {seq:.2f} s, {peak(runs, 'seq', 1):.0f} MiB")
    print(" " * 14 + "".join(f"{'N' + str(n):>8}" for n in cores))
    for d in DEPTHS:
        d = str(d)
        for what, cell in [("speedup", lambda n: f"{seq / total(runs, d, n):.2f}x"),
                           ("geomean", lambda n: f"{geomean(runs, d, n):.2f}x"),
                           ("amdahl p", lambda n: "-" if n == 1 else f"{amdahl(runs, d, n):.2f}"),
                           ("MiB", lambda n: f"{peak(runs, d, n):.0f}")]:
            print(f"  depth {d:<2} {what:<8}" + "".join(f"{cell(n):>8}" for n in cores))

if (RES / "seq-before.csv").exists() and (RES / "seq-after.csv").exists():
    before, after = load("seq-before"), load("seq-after")
    print("sequential solver, before -> after (summed over instances; memory is the largest)")
    for name, _ in SETS:
        b, a = ({k: v for k, v in runs.items() if f"/{name}-" in k[0]} for runs in (before, after))
        print(f"  {name}: " + ", ".join(
            f"{what} {f(b):.{p}f} -> {f(a):.{p}f}" for what, f, p in [
                ("time (s)", lambda r: total(r, "seq", 1), 2),
                ("allocated (GB)", lambda r: total(r, "seq", 1, "alloc_bytes") / 1e9, 1),
                ("memory (MiB)", lambda r: peak(r, "seq", 1), 0)]))
