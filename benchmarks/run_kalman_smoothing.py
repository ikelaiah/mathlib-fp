"""Measure fixed-interval smoothing or compare two saved FPC reports."""

import argparse
import hashlib
import json
import math
import platform
import subprocess
from pathlib import Path
from statistics import median

ROOT = Path(__file__).resolve().parents[1]
WORK = ROOT / "build-temp/smoothing222/performance"
SOURCE = Path("benchmarks/KalmanSmoothingEvidence.lpr")
FLAGS = ["-B", "-O3", "-FcUTF8", "-Fusrc", "-Fitests"]
MODES = ("filter", "complete", "full", "dropout", "gap")
SIZES = (1000, 10000)


def run(*args):
    return subprocess.check_output(args, cwd=ROOT, text=True).strip()


def measure(exe, mode, rows):
    heap, payload, earlier, final, *times = run(exe, mode, str(rows)).splitlines()
    base, previous, live, peak, allocations = map(int, heap.split())
    if not peak > previous >= base or not peak >= live > base:
        raise ValueError(
            f"{mode}: heap high-water mark not attributable to call: {heap}"
        )
    samples = list(map(float, times))
    return {
        "samples_ms": samples,
        "median_us_per_row": round(1000 * median(samples) / rows, 5),
        "allocations": allocations,
        "peak_bytes": peak - base,
        "live_bytes": live - base,
        "history_bytes": int(payload),
        "row8": list(map(float, earlier.split())),
        "final": list(map(float, final.split())),
    }


def validate(report):
    results = report["results"]
    if set(results) != set(map(str, SIZES)):
        raise ValueError("Unexpected row counts")
    for size, cases in results.items():
        if set(cases) != set(MODES):
            raise ValueError(f"{size}: missing workload")
        for mode, case in cases.items():
            samples = case["samples_ms"]
            if len(samples) != 5 or not all(
                math.isfinite(x) and x > 0 for x in samples
            ):
                raise ValueError(f"{mode}: invalid timings")
            if (
                round(1000 * median(samples) / int(size), 5)
                != case["median_us_per_row"]
            ):
                raise ValueError(f"{mode}: wrong timing summary")
            for key in ("row8", "final"):
                values = case[key]
                if len(values) != 6 or not all(map(math.isfinite, values)):
                    raise ValueError(f"{mode}: invalid state")
            payload = 0 if mode == "filter" else (2 * int(size) - 1) * 6 * 8
            if case["history_bytes"] != payload or case["peak_bytes"] < payload:
                raise ValueError(f"{mode}: incorrect preflight or peak")
            if (
                not case["peak_bytes"] >= case["live_bytes"] > 0
                or case["allocations"] <= 0
            ):
                raise ValueError(f"{mode}: invalid memory counters")
        for key in ("row8", "final"):
            if cases["complete"][key] != cases["full"][key]:
                raise ValueError("Complete and all-present states differ")
        if cases["filter"]["final"] != cases["dropout"]["final"]:
            raise ValueError("Terminal moments differ from filtering")
        if not cases["dropout"]["row8"][2] < cases["filter"]["row8"][2]:
            raise ValueError("No position variance reduction in outage")
        if cases["gap"]["final"][0] != 2 + int(size) * 0.25:
            raise ValueError("Prediction-only trajectory changed")
    small, large = (results[str(size)] for size in SIZES)
    for mode in MODES:
        for key in ("peak_bytes", "live_bytes", "allocations"):
            ratio = large[mode][key] / small[mode][key]
            if not 9 <= ratio <= 11:
                raise ValueError(f"{mode}: unexpected {key} growth {ratio}")


def compare(paths):
    win, linux = (json.loads(path.read_text(encoding="utf-8")) for path in paths)
    for report, host in ((win, "win64"), (linux, "linux")):
        if report["target"] != "x86_64-" + host:
            raise ValueError(f"Expected {host}")
        validate(report)
    for key in ("compiler", "flags", "sha256_lf"):
        if win[key] != linux[key]:
            raise ValueError(f"Unmatched builds: {key}")
    for size, cases in win["results"].items():
        for mode, a in cases.items():
            b = linux["results"][size][mode]
            error = max(
                abs(x - y) / max(1, abs(x))
                for key in ("row8", "final")
                for x, y in zip(a[key], b[key], strict=True)
            )
            if error > 1e-11:
                raise ValueError(f"{size} {mode}: scaled difference {error}")
            print(
                f"{size} {mode}: max scaled error {error:.3g}, Linux minus Win64 "
                f"peak {b['peak_bytes'] - a['peak_bytes']}, live {b['live_bytes'] - a['live_bytes']}, "
                f"allocations {b['allocations'] - a['allocations']}"
            )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--output", type=Path, default=WORK / "results.json")
    parser.add_argument("--compare", type=Path, nargs=2, metavar=("WIN64", "LINUX"))
    args = parser.parse_args()
    if args.compare:
        compare(args.compare)
        return
    target = run(args.compiler, "-iTP") + "-" + run(args.compiler, "-iTO")
    if target not in ("x86_64-win64", "x86_64-linux"):
        raise ValueError(f"Unsupported benchmark target {target}")
    WORK.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        [args.compiler, *FLAGS, f"-FU{WORK}", f"-FE{WORK}", SOURCE],
        cwd=ROOT,
        check=True,
    )
    exe = WORK / (SOURCE.stem + (".exe" if target.endswith("win64") else ""))
    results = {str(n): {mode: measure(exe, mode, n) for mode in MODES} for n in SIZES}
    paths = [
        SOURCE.as_posix(),
        "benchmarks/BenchmarkAllocations.pas",
        "benchmarks/run_kalman_smoothing.py",
        "tests/KalmanSmoothingFixtures.inc",
        "src/TimeSeriesLib.StateSpace.pas",
        "src/AlgebraLib.DenseSolvers.pas",
        "src/AlgebraLib.DenseMatrices.pas",
    ]
    hashes = {
        p: hashlib.sha256((ROOT / p).read_text(encoding="utf-8").encode()).hexdigest()
        for p in paths
    }
    cpu = platform.processor()
    if platform.system() == "Linux":
        cpu = next(
            (
                s.split(":", 1)[1].strip()
                for s in Path("/proc/cpuinfo").read_text().splitlines()
                if s.startswith("model name")
            ),
            cpu,
        )
    report = {
        "target": target,
        "cpu": cpu,
        "compiler": run(args.compiler, "-iV"),
        "flags": FLAGS,
        "sha256_lf": hashes,
        "results": results,
    }
    validate(report)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print("SMOOTHING_REPORT " + json.dumps(report, separators=(",", ":")))


if __name__ == "__main__":
    main()
