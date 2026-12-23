"""Measure the public Kalman calls in isolated processes with prebuilt inputs."""

import argparse
import hashlib
import json
import math
import os
import platform
import subprocess
from pathlib import Path
from statistics import median

ROOT = Path(__file__).resolve().parents[1]
WORK = ROOT / "build-temp/kalman221/performance"
MODES = ("legacy", "full", "dropout", "stream", "gap")
SIZES = (1000, 10000)


def run(*args):
    return subprocess.check_output(args, cwd=ROOT, text=True).strip()


def measure(exe, mode, rows):
    heap, state, *times = run(exe, mode, str(rows)).splitlines()
    base, previous, live, peak = map(int, heap.split())
    values = list(map(float, state.split()))
    samples = list(map(float, times))
    if len(values) != 7 or not all(map(math.isfinite, values)):
        raise ValueError(f"{mode}: invalid likelihood, mean or covariance")
    if len(samples) != 5 or not all(math.isfinite(v) and v > 0 for v in samples):
        raise ValueError(f"{mode}: invalid timings")
    if not (peak > previous >= base and peak >= live > base):
        raise ValueError(f"{mode}: heap peak not attributable to filtering: {heap}")
    return dict(samples_ms=samples, median_us_per_row=round(1000 * median(samples) / rows, 5),
                peak_bytes=peak-base, live_bytes=live-base, final=values)


def validate(results):
    for cases in results.values():
        for left, right in (("legacy", "full"), ("dropout", "stream")):
            if cases[left]["final"] != cases[right]["final"]:
                raise ValueError(f"{left} vs {right}: final results differ")
        if cases["gap"]["final"][0] != 0:
            raise ValueError("prediction-only rows changed likelihood")
    small, large = results.values()
    for metric in ("peak_bytes", "live_bytes"):
        if large["stream"][metric] > small["stream"][metric] + 4096:
            raise ValueError(f"streaming {metric} grew with history")
        for mode in ("legacy", "full", "dropout", "gap"):
            ratio = large[mode][metric] / small[mode][metric]
            if not 9 <= ratio <= 11:
                raise ValueError(f"{mode}: unexpected {metric} scaling: {ratio}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--output", type=Path, default=WORK / "results.json")
    args = parser.parse_args()
    WORK.mkdir(parents=True, exist_ok=True)
    source = "benchmarks/MaskedKalmanEvidence.lpr"
    flags = ["-B", "-O3", "-FcUTF8", "-Fusrc", "-Fitests"]
    target = run(args.compiler, "-iTP") + "-" + run(args.compiler, "-iTO")
    if target not in ("x86_64-win64", "x86_64-linux"):
        raise ValueError(f"expected native Win64 or Linux x86-64, got {target}")
    subprocess.run([args.compiler, *flags, f"-FU{WORK}", f"-FE{WORK}", source],
                   cwd=ROOT, check=True)
    exe = WORK / ("MaskedKalmanEvidence.exe" if os.name == "nt" else "MaskedKalmanEvidence")
    results = {}
    for rows in SIZES:
        results[str(rows)] = {mode: measure(exe, mode, rows) for mode in MODES}
    validate(results)
    inputs = [source, "benchmarks/run_masked_kalman.py", "src/TimeSeriesLib.StateSpace.pas",
              "tests/MaskedKalmanFixtures.inc"]
    hashes = {p: hashlib.sha256((ROOT / p).read_text(encoding="utf-8").encode()).hexdigest()
              for p in inputs}
    cpu = platform.processor()
    if platform.system() == "Linux":
        cpu = next((s.split(":", 1)[1].strip() for s in Path("/proc/cpuinfo").read_text().splitlines()
                    if s.startswith("model name")), cpu)
    report = dict(target=target, cpu=cpu, compiler=run(args.compiler, "-iV"),
                  flags=flags, sha256_lf=hashes, results=results)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print("KALMAN_REPORT " + json.dumps(report, separators=(",", ":")))


if __name__ == "__main__":
    main()
