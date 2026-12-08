import csv
import sys

from pathlib import Path

import matplotlib

matplotlib.use("Agg")

import matplotlib.pyplot as plt


RESULTS = Path(sys.argv[1])
PLOTS = RESULTS / "plots"

PLOTS.mkdir(parents=True, exist_ok=True)

ALGORITHMS = [
    "dijkstra",
    "dial",
    "radixheap",
]

with (RESULTS / "ss.csv").open() as f:
    rows = list(csv.DictReader(f))

families = sorted({
    row["family"] for row in rows
})

for family in families:
    for test in ["single", "random5"]:

        plt.figure(figsize=(9, 6))

        xkey = "C" if family.endswith("-C") else (
            "n" if family.startswith("USA-road") else "param"
        )

        for algorithm in ALGORITHMS:
            data = [
                row for row in rows
                if row["family"] == family
                and row["test"] == test
                and row["algorithm"] == algorithm
            ]

            data.sort(key=lambda row: int(row[xkey]))

            if not data:
                continue

            x = [
                int(row[xkey])
                for row in data
            ]

            y = [
                float(row["time_ms"])
                if row["status"] == "ok"
                and row["time_ms"]
                else float("nan")
                for row in data
            ]

            plt.plot(
                x,
                y,
                marker="o",
                label=algorithm,
            )

        plt.xscale("log", base=2)
        plt.yscale("log")

        plt.xlabel(
            "Maximum edge cost C"
            if xkey == "C"
            else "Number of vertices n"
        )

        plt.ylabel("Execution time [ms]")

        title = (
            "Single source"
            if test == "single"
            else "Average of five random sources"
        )

        plt.title(f"{family} — {title}")

        plt.grid(True, which="both", alpha=0.25)
        plt.legend()
        plt.tight_layout()

        plt.savefig(PLOTS / f"{family}.{test}.svg")
        plt.close()
