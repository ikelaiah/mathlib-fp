"""Measure portable Double solves against the released 2.34.0 unit."""
import argparse
import csv
import itertools
import math
from pathlib import Path
from statistics import median
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
BASE = "v2.34.0"
HEADER = "run,method,rows,cols,phase,version,allocations,peak_bytes,residual,error,us1,us2,us3,us4,us5"
CASES = list(itertools.product(("LU", "Cholesky"), (32, 96), (1, 8)))
PHASES = ("factor", "first", "retained", "batch", "refactor")
RUNS = (1, 2, 3)


def analyze(path):
    expected = {(r, *case, phase, v) for r, case, phase, v in
                itertools.product(RUNS, CASES, PHASES, ("control", "trial"))}
    expected.update((r, m, 2, 1, f"delta-2^-{e}", "both")
                    for r, m, e in itertools.product(RUNS, ("LU", "Cholesky"), (8, 24, 40)))
    expected.update((r, "product", n, 208-n, "inner-65", "both")
                    for r, n in itertools.product(RUNS, (16, 192)))
    data = {}
    with path.open(newline="") as f:
        reader = csv.reader(f)
        if next(reader, []) != HEADER.split(","):
            raise ValueError("Invalid solve header")
        for run, method, n, w, phase, v, calls, peak, residual, error, *samples in reader:
            key = (int(run), method, int(n), int(w), phase, v)
            if key not in expected:
                raise ValueError(f"Unexpected or duplicate row {key}")
            expected.remove(key)
            times = list(map(float, samples))
            stats = (int(calls), int(peak), float(residual), float(error))
            if len(times) != 5 or not all(math.isfinite(x) and x >= 0 for x in [*stats, *times]):
                raise ValueError(f"Invalid measurements {key}")
            sensitivity = phase.startswith("delta-")
            if (sensitivity and any(times)) or (not sensitivity and min(times) <= 0):
                raise ValueError(f"Invalid timing {key}")
            if stats[2] > 1e-12 or (not sensitivity and stats[3] > 1e-10):
                raise ValueError(f"Numerical failure {key}")
            data[key] = (median(times), *stats)
    if expected:
        raise ValueError(f"Missing {len(expected)} rows")
    wins = set()
    for case in CASES:
        ratios = {}
        for phase in PHASES:
            ratios[phase] = []
            for r in RUNS:
                old, new = (data[(r, *case, phase, v)] for v in ("control", "trial"))
                if phase == "retained" and (new[1] > old[1] or new[2] > old[2]):
                    raise ValueError(f"Extra retained-solve memory {case}")
                ratios[phase].append(old[0] / new[0])
            if median(ratios[phase]) < 1 / 1.05:
                print("Review", *case, phase, [round(x, 3) for x in ratios[phase]])
        success = sum(s >= 1.2 and b >= 1.05 for s, b in
                      zip(ratios["retained"], ratios["batch"]))
        print(*case, "retained %.3fx batch %.3fx" %
              (median(ratios["retained"]), median(ratios["batch"])), "wins", success)
        if success >= 2:
            wins.add(case)
    return wins


def measure(args):
    args.out.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=args.out.parent) as folder:
        work = Path(folder).resolve()
        source = subprocess.check_output(
            ["git", "show", f"{BASE}:src/AlgebraLib.DenseSolvers.pas"], cwd=ROOT)
        (work / "ControlSolvers.pas").write_bytes(source.replace(
            b"unit AlgebraLib.DenseSolvers;", b"unit ControlSolvers;", 1))
        flags = ["-O2", "-Cr", "-Co", "-Ci", "-Sa", "-gl"] if args.checked else ["-O3"]
        subprocess.run([args.compiler, "-B", "-FcUTF8", *flags, f"-Fu{work}",
                        f"-Fu{ROOT / 'src'}", f"-Fu{ROOT / 'benchmarks'}",
                        f"-FU{work}", f"-FE{work}", str(ROOT / "benchmarks/RepeatedSolves.lpr")],
                       check=True, timeout=180)
        exe = work / "RepeatedSolves"
        if exe.with_suffix(".exe").exists():
            exe = exe.with_suffix(".exe")
        rows = [subprocess.check_output([str(exe), str(r)], timeout=240, text=True)
                for r in RUNS]
        args.out.write_bytes((HEADER + "\n" + "".join(rows)).encode("ascii"))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--checked", action="store_true")
    parser.add_argument("--out", type=Path, default=ROOT / "build-temp/solves/samples.csv")
    parser.add_argument("--read", type=Path, nargs="+")
    args = parser.parse_args()
    if not args.read:
        measure(args)
    common = set.intersection(*(analyze(p) for p in args.read or [args.out]))
    print("Common cases", sorted(common))
    if args.read and len(args.read) > 1 and {c[0] for c in common} != {"LU", "Cholesky"}:
        raise SystemExit("No common improvement for both methods")
