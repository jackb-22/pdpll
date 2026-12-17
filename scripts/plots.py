"""Draw the scaling plots from results/uf100.csv and results/uuf100.csv.

Usage: uv run --with matplotlib python scripts/plots.py
"""
import csv
from collections import defaultdict
from statistics import median

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt

SETS = [("uf100", "SAT"), ("uuf100", "UNSAT")]
DEPTHS = [2, 4, 6, 8]
OUTCOMES = ["converted", "gcd", "fizzled", "dud", "overflowed"]


def load(name):
    runs = defaultdict(list)
    for r in csv.DictReader(open(f"results/{name}.csv")):
        runs[r["file"], r["depth"], int(r["cores"])].append(r)
    return runs


def total(runs, depth, cores):  # summed over instances, median over repetitions
    return sum(median(float(r["elapsed_s"]) for r in rs) for (f, d, n), rs in runs.items() if (d, n) == (depth, cores))


def style(ax, xlabel, ylabel):
    ax.set_xlabel(xlabel)
    ax.set_ylabel(ylabel)
    ax.grid(True, color="0.6", linewidth=0.6)
    ax.spines["top"].set_visible(False)
    ax.spines["right"].set_visible(False)


data = {name: load(name) for name, _ in SETS}
cores = sorted({n for (_, d, n) in data["uf100"] if d != "seq"})

fig, axes = plt.subplots(1, 2, figsize=(9, 3.6))
for ax, (name, label) in zip(axes, SETS):
    seq = total(data[name], "seq", 1)
    ax.plot([0, max(cores)], [0, max(cores)], color="red", linewidth=1.2)
    for d in DEPTHS:
        ax.plot(cores, [seq / total(data[name], str(d), n) for n in cores], marker="o", markersize=4, label=f"depth {d}")
    style(ax, "Cores (-N)", "Speedup over sequential")
    ax.set_title(f"{name} ({label}), 8 instances", fontsize=9)
    ax.legend(fontsize=7)
fig.tight_layout()
fig.savefig("results/speedup.png", dpi=200)

fig, axes = plt.subplots(1, 2, figsize=(9, 3.6))
for ax, (name, label) in zip(axes, SETS):
    for n in [1, max(cores)]:
        ax.plot(DEPTHS, [total(data[name], str(d), n) for d in DEPTHS], marker="o", markersize=4, label=f"-N{n}")
    ax.axhline(total(data[name], "seq", 1), color="red", linewidth=1.2, label="sequential")
    style(ax, "Depth", "Elapsed time (s), summed")
    ax.set_title(f"{name} ({label})", fontsize=9)
    ax.legend(fontsize=7)
fig.tight_layout()
fig.savefig("results/depth.png", dpi=200)

fig, axes = plt.subplots(1, 2, figsize=(9, 3.6))
for ax, (name, label) in zip(axes, SETS):
    rows = [rs[0] for (f, d, n), rs in data[name].items() if d != "seq" and n == max(cores)]
    bottom = [0] * len(DEPTHS)
    for o in OUTCOMES:
        h = [sum(int(r[o]) for r in rows if r["depth"] == str(d)) for d in DEPTHS]
        ax.bar([str(d) for d in DEPTHS], h, bottom=bottom, label="GC'd" if o == "gcd" else o)
        bottom = [b + x for b, x in zip(bottom, h)]
    style(ax, "Depth", f"Sparks at -N{max(cores)}, summed")
    ax.set_title(f"{name} ({label})", fontsize=9)
    ax.legend(fontsize=7)
fig.tight_layout()
fig.savefig("results/sparks.png", dpi=200)

for name, label in SETS:
    seq = total(data[name], "seq", 1)
    print(f"{name} ({label}): sequential {seq:.2f} s")
    for d in DEPTHS:
        print(f"  depth {d}: " + "  ".join(f"N{n} {seq / total(data[name], str(d), n):.2f}x" for n in cores))
