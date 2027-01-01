"""Measure contiguous Double vector paths and optional single-thread NumPy peers."""

import argparse
import json
import os
import platform
from pathlib import Path
import statistics
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
METHODS = ("add", "add_into", "chain", "chain_into", "axpy_into", "loop_only",
           "checked_loop", "bits_loop")


def summarize(samples, **info):
    return dict(**info, median_ns=round(statistics.median(samples), 3),
                batches_ns=[round(x, 3) for x in samples])


def pascal(exe, n):
    data = {key: [] for key in METHODS}
    memory = {}
    for row in subprocess.check_output([str(exe), str(n)], text=True).splitlines():
        key, calls, peak, reps, elapsed = row.split()
        data[key].append(1e6 * int(elapsed) / (int(reps) * n))
        memory[key] = dict(calls=int(calls), extra_bytes=int(peak), reps=int(reps))
    if any(len(rows) != len(METHODS) for rows in data.values()):
        raise ValueError("missing timing samples")
    return {k: summarize(v, **memory[k]) for k, v in data.items()}


def numpy_peer(np, n):
    i = np.arange(n)
    x, y = (i % 1024 - 512) / 512.0, (i % 257 - 128) / 128.0
    out, mask = np.empty_like(x), np.empty_like(x, dtype=bool)

    def add():
        np.add(x, y, out=out)

    def chain():
        np.multiply(x, 1.5, out=out)
        if not np.isfinite(out, out=mask).all():
            raise ValueError("nonfinite intermediate")
        np.add(out, y, out=out)

    def checked(op):
        def run():
            for vec in (x, y):
                if not np.isfinite(vec, out=mask).all():
                    raise ValueError("nonfinite input")
            op()
        return run

    def batch(op, reps):
        start = time.perf_counter_ns()
        for _ in range(reps):
            op()
        return time.perf_counter_ns() - start

    ops = {"add_into": checked(add), "chain_into": checked(chain)}
    samples, reps = {}, {}
    for key, op in ops.items():
        samples[key], reps[key] = [], 1
        while batch(op, reps[key]) < 40_000_000:
            reps[key] *= 2
    for j in range(len(METHODS)):
        for key in list(ops)[::1 if j % 2 == 0 else -1]:
            samples[key].append(batch(ops[key], reps[key]) / (reps[key] * n))
            np.testing.assert_array_equal(out, (1.5 if key == "chain_into" else 1) * x + y)
    return {k: summarize(v, reps=reps[k]) for k, v in samples.items()}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--numpy", action="store_true")
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--sizes", nargs="+", type=int, default=[1024, 65536, 1048576])
    args = parser.parse_args()
    flags = ["-B", "-FcUTF8", "-O3"]
    cpu = platform.processor()
    if Path("/proc/cpuinfo").exists():
        cpu = next((s.split(":", 1)[1].strip() for s in Path("/proc/cpuinfo").read_text()
                    .splitlines() if s.startswith("model name")), cpu)
    report = dict(cpu=cpu, system=platform.platform(), python=platform.python_version(),
                  fpc=subprocess.check_output([args.compiler, "-iV"], text=True).strip(),
                  flags=flags, unit="ns per element", results={})
    if args.numpy:
        for var in ("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS"):
            os.environ[var] = "1"
        import numpy as np
        report["numpy"] = np.__version__
    with tempfile.TemporaryDirectory() as temp:
        source = ROOT / "benchmarks/VectorBaseline.lpr"
        subprocess.run([args.compiler, *flags, f"-Fu{ROOT / 'src'}", f"-Fu{source.parent}",
                        f"-FU{temp}", f"-FE{temp}", str(source)], cwd=temp, check=True,
                       stdout=sys.stderr)
        exe = Path(temp) / ("VectorBaseline.exe" if os.name == "nt" else "VectorBaseline")
        for n in args.sizes:
            row = report["results"][n] = {"pascal": pascal(exe, n)}
            if args.numpy:
                row["numpy"] = numpy_peer(np, n)
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
