#!/usr/bin/env python3
"""Compare the Pascal FIR implementation with centered window and direct DTFT sums."""

import argparse
import math
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def reference(n, rate, cutoff, window):
    mid = n // 2
    taps = []
    for k in range(-mid, mid + 1):
        angle = math.pi * k / mid
        weight = (1, 0.54 + 0.46 * math.cos(angle),
                  math.cos(angle / 2) ** 2,
                  0.42 + 0.5 * math.cos(angle) + 0.08 * math.cos(2 * angle))[window]
        x = math.tau * k * cutoff / rate
        taps.append(weight * (math.sin(x) / x if k else 1))
    total = math.fsum(taps)
    return [v / total for v in taps]


def direct(taps, rate, f):
    angles = [math.tau * k * f / rate for k in range(len(taps))]
    return complex(math.fsum(v * math.cos(a) for v, a in zip(taps, angles)),
                   -math.fsum(v * math.sin(a) for v, a in zip(taps, angles)))


def check(exe, n, rate, cutoff, window, grid):
    args = [n, rate, cutoff, window, *grid]
    output = subprocess.check_output([str(exe), *map(str, args)], text=True).splitlines()
    if len(output) != 1 + n + len(grid) or int(output[0]) != n // 2:
        raise ValueError("wrong FIR dimensions or delay")
    taps = list(map(float, output[1:1+n]))
    response = [complex(*map(float, line.split())) for line in output[1+n:]]
    if not all(map(math.isfinite, taps + list(map(abs, response)))):
        raise ValueError("nonfinite result")
    target = reference(n, rate, cutoff, window)
    tap_error = max(abs(x - y) for x, y in zip(taps, target))
    response_error = max(abs(h - direct(target, rate, f)) for h, f in zip(response, grid))
    if tap_error > 1e-12 or response_error > 1e-11:
        raise ValueError((n, rate, cutoff, window, tap_error, response_error))
    if (n, window) == (65, 1):
        ripple = max(abs(abs(h) - 1) for h, f in zip(response, grid) if f <= 3000)
        stop = max(abs(h) for h, f in zip(response, grid) if f >= 6600)
        print(f"65-tap Hamming grid: max pass error={ripple:.8g}, max stop gain={stop:.8g}")
    return tap_error, response_error


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--work-dir", type=Path, default=ROOT / "build-temp/fir-response")
    args = parser.parse_args()
    args.work_dir.mkdir(parents=True, exist_ok=True)
    geometries = [
        (3, 8000, 2000, [4000, 1000, 0]),
        (33, 44100, 3700, [0, 100.25, 3700, 6243.5, 22050]),
        (65, 48000, 4800, list(range(0, 24001, 100))),
        (16385, 512, 0.4375, [0, 0.125, 0.4375, 0.9, 128, 256]),
    ]
    with tempfile.TemporaryDirectory(dir=args.work_dir.resolve()) as tmp:
        subprocess.run([args.compiler, "-B", "-O3", "-FcUTF8", f"-Fu{ROOT / 'src'}",
                        f"-FU{tmp}", f"-FE{tmp}", str(ROOT / "benchmarks/FIRResponseProbe.lpr")],
                       check=True, cwd=tmp)
        [exe] = [p for p in Path(tmp).iterdir() if p.name in ("FIRResponseProbe", "FIRResponseProbe.exe")]
        errors = [check(exe, n, rate, cutoff, window, grid)
                  for n, rate, cutoff, grid in geometries for window in range(4)]
    print(f"{len(errors)} filters, {4*sum(len(g) for _, _, _, g in geometries)} frequencies")
    print(f"Max errors: taps={max(e[0] for e in errors):.4g}, response={max(e[1] for e in errors):.4g}")


if __name__ == "__main__":
    main()
