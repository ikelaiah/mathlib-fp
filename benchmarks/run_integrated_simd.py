"""Run or validate paired default/SSE2 or SSE2/AVX2 library benchmarks on x86-64."""

import argparse
import math
import os
from pathlib import Path
from statistics import median
import subprocess

from summarize_simd import SHAPES, SQUARE, TALL, WIDE

ROOT = Path(__file__).resolve().parents[1]
BUILDS = ("default", "sse2")
RUNS = range(1, 4)
SAMPLES = range(1, 8)


def measure(compiler, work, builds=BUILDS):
    binaries = {}
    for build in builds:
        out = work / build
        out.mkdir(parents=True, exist_ok=True)
        flags = ["-dMFP_DENSE_SSE2"] if build == "sse2" else []
        if build == "avx2":
            flags = ["-dMFP_DENSE_AVX2"]
        subprocess.run(
            [compiler, "-B", "-O3", "-FcUTF8", "-Fusrc", "-Fubenchmarks",
             f"-FU{out}", f"-FE{out}", *flags, "benchmarks/SimdDoubleIntegrated.lpr"],
            check=True, cwd=ROOT,
        )
        binaries[build] = out / ("SimdDoubleIntegrated.exe" if os.name == "nt"
                                  else "SimdDoubleIntegrated")
    rows = []
    for run in RUNS:
        for build in builds if run % 2 else reversed(builds):
            result = subprocess.run([str(binaries[build]), str(run)], cwd=ROOT,
                                    check=True, stdout=subprocess.PIPE, text=True)
            batch = result.stdout.splitlines()
            if len(batch) != len(SHAPES) * len(SAMPLES) or any(
                    not line.startswith(f"API,{build},{run},") for line in batch):
                raise ValueError(f"Unexpected output from {build} run {run}")
            rows.extend(batch)
            print(result.stdout, end="", flush=True)
    return rows


def summarize(rows, builds=BUILDS):
    groups = {(r, s, b): {} for r in RUNS for s in SHAPES for b in builds}
    for row in rows:
        prefix, build, run, shape, sample, workers, *fields = row.split(",")
        key = (int(run), shape, build)
        values = tuple(map(float, fields))
        if (prefix != "API" or key not in groups or int(sample) not in SAMPLES
                or int(sample) in groups[key] or len(values) != 4
                or int(workers) != (2 if shape == "64x64x64" else 4)
                or not all(math.isfinite(x) and x > 0 for x in values)):
            raise ValueError(f"Invalid or duplicate measurement: {row}")
        groups[key][int(sample)] = values
    if any(len(group) != len(SAMPLES) for group in groups.values()):
        raise ValueError("Incomplete integrated measurements")
    medians = {key: tuple(map(median, zip(*group.values())))
               for key, group in groups.items()}
    qualified = set(SHAPES)
    print(f"run shape {builds[0]}_ms {builds[1]}_ms blocked_gain auto_gain parallel_gain scalar_gain")
    for run in RUNS:
        for shape in SHAPES:
            base, opt = (medians[run, shape, b] for b in builds)
            gains = [base[i] / opt[i] for i in range(3)] + [opt[3] / opt[0]]
            print(run, shape, *(f"{v:.3f}" for v in (base[0], opt[0], *gains)))
            if gains[0] < 1.20 or gains[3] < 1.10:
                qualified.discard(shape)
            if min(gains) < 1 / 1.05:
                print(f"Review slowdown in run {run} for {shape}")
    passed = SQUARE in qualified and bool(qualified.intersection((TALL, WIDE)))
    print("Integrated timing threshold:", "PASS" if passed else "REVIEW")
    return passed


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--work-dir", type=Path, default=ROOT / "build-temp/simd-integrated")
    parser.add_argument("--input", type=Path, help="Validate captured CSV instead of compiling")
    parser.add_argument("--avx2", action="store_true", help="Compare SSE2 with AVX2")
    args = parser.parse_args()
    builds = ("sse2", "avx2") if args.avx2 else BUILDS
    if args.input:
        summarize(args.input.read_text(encoding="utf-8-sig").splitlines(), builds)
    else:
        work = args.work_dir.resolve()
        rows = measure(args.compiler, work, builds)
        summarize(rows, builds)
        (work / "samples.csv").write_text("\n".join(rows) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
