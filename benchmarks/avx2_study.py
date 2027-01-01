"""Reproduce the 2.33 paired matrix experiment and FFT timer checks."""
import argparse
import csv
import json
import math
import os
from pathlib import Path
import statistics
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
SHAPES = ("64x64x64", "127x129x65", "256x256x256", "512x128x256", "128x512x256")
RUNS = range(1, 4)
EXE = ".exe" if os.name == "nt" else ""


def execute(*args):
    result = subprocess.run(args, cwd=ROOT, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, text=True, errors="replace")
    if result.returncode:
        raise RuntimeError(result.stdout[-2500:])
    return result.stdout


def measure(compiler, work):
    for name, flags in (("checked", ["-O2", "-gl", "-gh", "-Cr", "-Co", "-Ci", "-Sa"]),
                        ("optimized", ["-O3"])):
        target = work / name
        target.mkdir(parents=True, exist_ok=True)
        execute(compiler, "-B", *flags, "-dMFP_STUDY_AVX2", "-FcUTF8", "-Fusrc",
                "-Fubenchmarks", f"-FU{target}", f"-FE{target}",
                "benchmarks/SimdDoubleEvidence.lpr")
        program = target / ("SimdDoubleEvidence" + EXE)
        checks = execute(program)
        print(checks)
        if name == "checked" and "0 unfreed memory blocks : 0" not in checks.splitlines():
            raise ValueError("Heap trace missing or not clean")
    with (work / "matrix.csv").open("w", encoding="ascii", newline="") as out:
        for run in RUNS:
            lines = execute(program, str(run)).splitlines()
            if sum("zero allocations" in line for line in lines) != len(SHAPES):
                raise ValueError("Missing memory checks")
            for line in lines:
                if line.startswith("AVX,"):
                    print(line, file=out)


def fft(compiler, work):
    check = [sys.executable, "tools/check_performance_evidence.py", "--compiler", compiler,
             "--manifest", "docs/releases/2.32.0/performance-evidence.json"]
    for run in RUNS:
        directory = work / f"fft{run}"
        print(execute(*check, "--work-dir", directory).strip())
        report = json.loads((directory / "performance-results.json").read_text())
        rows = [r for r in report["rows"] if r["id"].startswith("dsp-fft-large-")]
        if len(rows) != 2 or any(r["warm_iterations"] != 5 or r["warm_ms"] <= 0
                                 or r["cold_ms"] <= 0 for r in rows):
            raise ValueError("Incomplete FFT timer sample")
        for row in rows:
            print("FFT", run, row["id"], row["cold_ms"], row["warm_ms"], sep=",")
        for comparison in report["comparisons"]:
            if comparison["status"] != "pass":
                print("Review", comparison)


def summarize(path):
    samples = {}
    with path.open(encoding="ascii", newline="") as source:
        for label, run, shape, sample, *fields in csv.reader(source):
            key = (int(run), shape, int(sample))
            values = tuple(map(float, fields))
            if (label != "AVX" or key in samples or len(values) != 5 or
                    not all(math.isfinite(v) and v > 0 for v in values)):
                raise ValueError(f"Invalid measurement {key}")
            samples[key] = values
    expected = {(run, shape, sample) for run in RUNS for shape in SHAPES
                for sample in range(8)}
    if samples.keys() != expected:
        raise ValueError("Incomplete or unexpected matrix panel")
    passed = set()
    print("shape run median_ms(blocked scalar SSE2 AVX2) median_speedup_vs(blocked scalar SSE2)")
    for shape in SHAPES:
        ratios = []
        for run in RUNS:
            rows = [samples[run, shape, i][1:] for i in range(1, 8)]
            medians = [statistics.median(col) for col in zip(*rows)]
            speed = [statistics.median(row[i] / row[-1] for row in rows) for i in range(3)]
            print(shape, run, *(f"{x:.3f}" for x in medians + speed))
            ratios.extend(speed)
        if min(ratios) >= 1.20:
            passed.add(shape)
        if min(ratios) < 1 / 1.05:
            print("Review slowdown", shape)
    print("Qualified shapes:", sorted(passed))
    return passed


def timing_gate(panels):
    common = set(SHAPES)
    for path in panels:
        print(path)
        common.intersection_update(summarize(path))
    return bool(panels and SHAPES[2] in common and common.intersection(SHAPES[3:]))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--work-dir", type=Path, default=ROOT / "build-temp/avx2-study")
    parser.add_argument("--summarize", type=Path, nargs="+", help="Check previously saved panels")
    args = parser.parse_args()
    if args.summarize:
        panels = args.summarize
    else:
        work = args.work_dir.resolve()
        measure(args.compiler, work)
        fft(args.compiler, work)
        panels = [work / "matrix.csv"]
    if not timing_gate(panels):
        sys.exit("Timing gate: DEFER")
    print("Timing gate: PASS")


if __name__ == "__main__":
    main()
