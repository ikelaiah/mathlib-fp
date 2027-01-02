"""Reproduce the 2.34 decision and report per-process tradeoffs."""
import argparse
import csv
import math
from collections import defaultdict
from pathlib import Path
from statistics import median

from worker_study import HEADER, validate


def repay(overhead, saving):
    """Smallest sustained break-even batch, with the first call counted once."""
    if saving <= 0:
        return None
    return 1 + max(0, math.ceil(overhead / saving))


def metrics(samples):
    first, *warm = samples
    setup, close = first[3:]
    serial, fresh, reused = map(median, zip(*warm))
    serial_gain = median(s / r for s, f, r in warm)
    fresh_gain = median(f / r for s, f, r in warm)
    cost = setup + first[2] + close
    return {
        "setup_ms": setup, "first_ms": first[2], "close_ms": close,
        "serial_ms": serial, "fresh_ms": fresh, "reused_ms": reused,
        "products_per_s": 1000 / reused,
        "fresh_gain": fresh_gain, "serial_gain": serial_gain,
        "calls_vs_fresh": repay(cost - first[1], fresh - reused),
        "calls_vs_serial": repay(cost - first[0], serial - reused),
        "slow_vs_fresh": 1 / fresh_gain > 1.05,
        "slow_vs_serial": 1 / serial_gain > 1.05,
        "passes": fresh_gain >= 1.15 and serial_gain >= 1.05,
    }


def read_panel(path):
    with path.open(newline="") as stream:
        reader = csv.reader(stream)
        if next(reader, None) != HEADER.split(","):
            raise ValueError(f"Unexpected header in {path}")
        rows = list(reader)
    validate(rows)
    groups = defaultdict(dict)
    for build, run, shape, requested, active, sample, *values in rows:
        key = build, shape, int(requested), int(active), int(run)
        groups[key][int(sample)] = [float(v) for v in values if v]
    for key, samples in groups.items():
        result = metrics([samples[i] for i in range(8)])
        if key[3] == 1:
            result["passes"] = False
        yield key, result


def qualifying(panel):
    counts = defaultdict(int)
    for (*case, run), result in panel:
        counts[tuple(case)] += int(result["passes"])
    return {case for case, count in counts.items() if count >= 2}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("panels", nargs="+", type=Path)
    parser.add_argument("--details", type=Path, help="Write process medians and crossover estimates")
    args = parser.parse_args()
    winners, details = [], []
    for path in args.panels:
        panel = list(read_panel(path))
        winners.append(qualifying(panel))
        print(path, len(winners[-1]), "qualifying cases")
        for (build, shape, requested, active, run), result in panel:
            details.append(dict(panel=path.stem, build=build, shape=shape,
                                requested=requested, active=active, run=run, **result))
        for baseline in ("fresh", "serial"):
            slow = sum(r["slow_vs_" + baseline] for key, r in panel if key[3] > 1)
            print(f"  {slow} multi-worker process medians >5% slower than {baseline}")
    print("Common timing passes (build, shape, requested, active)")
    for case in sorted(set.intersection(*winners)):
        print(*case)
    if args.details:
        with args.details.open("w", newline="") as output:
            writer = csv.DictWriter(output, fieldnames=list(details[0]), lineterminator="\n")
            writer.writeheader()
            writer.writerows(details)


if __name__ == "__main__":
    main()
