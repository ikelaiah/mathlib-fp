"""Measure direct and gathered selection with the same reduction kernel."""

import argparse
import csv
from io import StringIO
from pathlib import Path
from statistics import median
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    samples = {}
    with tempfile.TemporaryDirectory() as directory:
        subprocess.run([args.compiler, "-B", "-FcUTF8", "-O3", "-Fusrc", "-Fubenchmarks",
                        "-FU" + directory, "-FE" + directory, "benchmarks/ChannelStudy.lpr"],
                       cwd=ROOT, check=True)
        exe = Path(directory) / "ChannelStudy"
        with args.output.open("w", newline="", encoding="utf-8") as output:
            for run in range(3):
                rows = list(csv.DictReader(StringIO(subprocess.check_output([str(exe)], text=True))))
                if len(rows) != 108:
                    raise ValueError("incomplete report")
                if not run:
                    writer = csv.DictWriter(output, ["run", *rows[0]])
                    writer.writeheader()
                for row in rows:
                    writer.writerow(dict(run=run, **row))
                    frames, width, passes, gather, batch, calls, peak, reps, ticks, hz = map(int, row.values())
                    key = frames, width, passes
                    buckets = samples.setdefault(key, {})
                    values = buckets.setdefault((run, gather), [])
                    if batch != len(values) or ticks <= 0:
                        raise ValueError("invalid batch")
                    values.append(1e9 * ticks / (hz * reps))
                    buckets["peak", gather] = peak
    for key, data in sorted(samples.items()):
        ratios = [median(data[i, 1]) / median(data[i, 0]) for i in range(3)]
        print(*key, "peak", data["peak", 0], data["peak", 1],
              "gather/direct", *(round(x, 3) for x in ratios), "median", round(median(ratios), 3))


if __name__ == "__main__":
    main()
