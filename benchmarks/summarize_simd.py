"""Validate SimdDoubleEvidence rows and report per-process medians in ms."""

import statistics
import sys
from math import isfinite
from pathlib import Path

SHAPES = ("64x64x64", "127x129x65", "256x256x256", "512x128x256", "128x512x256")
SQUARE, TALL, WIDE = SHAPES[2:]


def summarize(lines):
    samples = {(run, shape): {} for run in range(1, 4) for shape in SHAPES}
    for line in lines:
        if not line.startswith("SIMD,"):
            continue
        _, run, shape, sample, *fields = line.split(",")
        group = samples[int(run), shape]
        values = tuple(map(float, fields))
        if len(values) != 6 or not all(isfinite(v) and v > 0 for v in values):
            raise ValueError(f"Invalid timings: {line}")
        if int(sample) in group:
            raise ValueError(f"Repeated sample: {line}")
        group[int(sample)] = values

    qualified = set(SHAPES)
    print("run shape blocked scalar sse2 scalar_core sse2_core control "
          "blocked/sse2 scalar/sse2 core/control")
    for (run, shape), group in samples.items():
        if set(group) != set(range(1, 8)):
            raise ValueError(f"Incomplete run {run} for {shape}")
        times = list(map(statistics.median, zip(*group.values())))
        blocked, scalar, vector, _, core, control = times
        ratios = [blocked / vector, scalar / vector, core / control]
        print(run, shape, *(f"{v:.3f}" for v in times + ratios))
        if ratios[0] < 1.20 or ratios[1] < 1.10:
            qualified.discard(shape)
        if vector > 1.05 * min(blocked, scalar):
            print(f"Investigate regression in run {run} for {shape}")
    passed = SQUARE in qualified and bool(qualified.intersection((TALL, WIDE)))
    print("Timing threshold:", "PASS" if passed else "DEFER")


if __name__ == "__main__":
    summarize(Path(sys.argv[1]).read_text(encoding="utf-8-sig").splitlines())
