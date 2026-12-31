"""Check the Pascal prototype or public reduction API against NumPy and exact binary64 fixtures."""

import argparse
import math
import os
import re
import statistics
import subprocess
import tempfile
from fractions import Fraction
from itertools import product
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
BENCH = ROOT / "benchmarks"
NAME = "ArrayReductionFeasibility"
FIELDS = ("sum", "mean", "min", "max", "argmin", "argmax", "var", "std", "var1", "std1")
STRESS = {
    "cancellation": [1e16, 1, -1e16],
    "rounded-center": [1e16, 1e16 + 2],
    "large-offset": [1e12 + (i % 7) / 1024 for i in range(4097)],
    "constant": [0.1] * 1001,
    "mixed": [1e16, 1, -1e16, 0.25] * 256,
    "tiny": [1e-100, 2e-100, 4e-100],
    "large": [1e100, -2e100, 4e100],
}


def cases():
    for shape, axis, issue in [
        ((), 0, "axis"), ((2, 3), -1, "axis"), ((0, 1), 2, "axis"),
        ((2147483647, 0, 2147483647), 1, "size"),
    ]:
        yield shape, axis, False, [1] * math.prod(shape), issue
    shapes = [s for rank in range(1, 5) for s in product(range(4), repeat=rank)]
    shapes += [(2, 1, 3, 1, 4), (1,) * 30 + (2, 3), (2, 37, 5)]
    for shape in shapes:
        # Repeated extrema exercise first-index tie breaking.
        values = [((i * 5 + i // 3) % 7 - 3) / 4 for i in range(math.prod(shape))]
        for axis, keep in product(range(len(shape)), (False, True)):
            yield shape, axis, keep, values, None
    for name, values in STRESS.items():
        yield (len(values),), 0, False, values, name


def numpy_columns(a, axis, keep):
    kw = dict(axis=axis, keepdims=keep)
    columns = [np.sum(a, **kw)]
    if a.shape[axis]:
        columns.extend(fn(a, **kw) for fn in (np.mean, np.min, np.max, np.argmin, np.argmax,
                                               np.var, np.std))
        if a.shape[axis] > 1:
            columns.extend(fn(a, ddof=1, **kw) for fn in (np.var, np.std))
    return columns


def exact_columns(values):
    # Compute the mean and central moment without rounding any intermediate.
    data = list(map(Fraction.from_float, map(float, values)))
    total = sum(data)
    mean = total / len(data)
    ss = sum((v - mean) ** 2 for v in data)
    result = [float(total), float(mean), min(values), max(values),
              values.index(min(values)), values.index(max(values))]
    for n in (len(data), len(data) - 1):
        variance = float(ss / n)
        result.extend((variance, math.sqrt(variance)))
    return result


def verify(output, inputs, verbose=True, library=False):
    lines = iter(output.splitlines())
    comparisons = rejected = count = 0
    peak = 0.0
    for shape, axis, keep, values, label in inputs:
        header = next(lines)
        if label in ("axis", "size"):
            if header != label:
                raise ValueError((shape, axis, header, label))
            rejected += 1
            continue
        expected = numpy_columns(np.array(values, dtype=np.float64).reshape(shape), axis, keep)
        out_shape = expected[0].shape
        size = math.prod(out_shape)
        if tuple(map(int, header.split())) != (len(out_shape), *out_shape, size):
            raise ValueError(("shape", shape, axis, keep, header, out_shape))
        count += 1
        rows = [list(map(float, next(lines).split())) for _ in range(size)]
        baseline = None
        if not library and len(shape) == 1 and len(values) > 1:
            baseline = list(map(float, next(lines).split()))
        if label:
            exact = exact_columns(values)
            if verbose and baseline is not None:
                print(f"{label}: sum {rows[0][0]:.10g} (StatsKit {baseline[0]:.10g}), "
                      f"sample variance {rows[0][8]:.10g} (StatsKit {baseline[1]:.10g}, "
                      f"online {baseline[2]:.10g}, NumPy {expected[8]:.10g})")
            expected = [np.asarray(v) for v in exact]
        for i, row in enumerate(rows):
            if len(row) != len(expected):
                raise ValueError(("undefined reductions", shape, axis, i, row))
            for j, got in enumerate(row):
                wanted = float(expected[j].flat[i])
                if not math.isfinite(got):
                    raise ValueError((label, FIELDS[j], got))
                error = abs(got - wanted) / max(1.0, abs(wanted))
                peak = max(peak, error)
                # Exact order, index, integer and dyadic sums. Tiny stress
                # variances need a relative check even when below 1e-12.
                if (j in (0, 2, 3, 4, 5) and wanted != got) or error > 1e-12 or (
                    label and not math.isclose(got, wanted, rel_tol=1e-12, abs_tol=0)
                ):
                    raise ValueError((label, shape, axis, keep, i, FIELDS[j], got, wanted))
                comparisons += 1
    if next(lines, None) is not None:
        raise ValueError("unexpected extra results")
    if not verbose:
        return
    if not library:
        print("Example 62 retained-axis centering passed")
    print(f"{count} layouts including {len(STRESS)} exact fixtures, {rejected} rejections, "
          f"{comparisons} values, maximum scaled error {peak:.4g}")


def profile(exe, library=False):
    if library:
        flag = "--public-profile"
        methods = ("ExportGather", "PublicMean", "PublicVariance", "PublicArgMax")
    else:
        flag = "--profile"
        methods = ("ExportGather", "PackedMean", "DirectMean", "DirectVariance")
    rows = subprocess.check_output([exe, flag], cwd=exe.parent, text=True, timeout=180)
    groups = {}
    for line in rows.splitlines():
        samples, axis, method, size, peak, calls, elapsed, repeats = line.split()
        key = (int(samples), int(axis), method)
        groups.setdefault(key, []).append((int(peak), int(calls), float(elapsed) / int(repeats)))
        if method.startswith("Direct") and (int(calls) != 1 or int(peak) > 8 * int(size) + 512):
            raise ValueError(("unexpected direct storage", line))
    print("samples axis method peak_bytes allocations median_ms min_ms max_ms")
    for samples, axis in [(1024, 1), (8192, 0), (8192, 1), (8192, 2)]:
        for method in methods:
            group = groups[samples, axis, method]
            if len(group) != 5:
                raise ValueError("missing timing samples")
            peaks, calls, times = zip(*group)
            print(samples, axis, method, max(peaks), max(calls),
                  *(f"{f(times):.3f}" for f in (statistics.median, min, max)))


def compile_probe(compiler, folder, source, flags):
    result = subprocess.run([compiler, "-B", "-FcUTF8", *flags, f"-Fu{ROOT / 'src'}",
                             f"-Fu{BENCH}", f"-FU{folder}", f"-FE{folder}", source],
                            cwd=folder, stdout=subprocess.PIPE, text=True, timeout=120)
    if result.returncode:
        raise RuntimeError(result.stdout)
    return folder / (source.stem + (".exe" if os.name == "nt" else ""))


def check_faults(compiler):
    # Change one expression at a time. Compilation failures, crashes and
    # unrelated mismatches must never count as detection.
    faults = [
        ("Total + Correction;", "Total;", "sum"),
        ("SS / (N - 1),", "SS / N,", "var1"),
        (" - Residual * (Residual / N);", ";", "var"),
        ("< V[Base + Lo * Step]", "<= V[Base + Lo * Step]", "argmin"),
        ("> V[Base + Hi * Step]", ">= V[Base + Hi * Step]", "argmax"),
        ("StableSum(V, Base, N, Step)", "StableSum(V, Base, N, 1)", "sum"),
    ]
    inputs = [((3,), 0, False, STRESS["cancellation"], "cancellation"),
              ((2,), 0, False, STRESS["rounded-center"], "rounded-center"),
              ((2, 2), 0, True, [2, 3, 2, 3], None)]
    original = (BENCH / (NAME + ".lpr")).read_text()
    with tempfile.TemporaryDirectory() as tmp:
        exe = compile_probe(compiler, Path(tmp), BENCH / (NAME + ".lpr"), ["-O3"])
        verify(subprocess.check_output([exe], input=encode(inputs), text=True,
                                       cwd=tmp, timeout=30), inputs, verbose=False)
    print("Mutation control passed")
    for before, after, field in faults:
        if original.count(before) != 1:
            raise ValueError(("ambiguous fault", before))
        with tempfile.TemporaryDirectory() as tmp:
            source = Path(tmp) / (NAME + ".lpr")
            source.write_text(original.replace(before, after))
            exe = compile_probe(compiler, Path(tmp), source, ["-O3"])
            output = subprocess.check_output([exe], input=encode(inputs), text=True,
                                             cwd=tmp, timeout=30)
            try:
                verify(output, inputs, verbose=False)
            except ValueError as error:
                detail = error.args[0]
                if len(detail) != 8 or detail[5] != field:
                    raise
                print(f"Detected {before} -> {after} via {field}")
            else:
                raise ValueError(("undetected fault", before))


def encode(inputs):
    return "".join(" ".join(map(str, (len(s), *s, axis, int(keep), len(v), *v))) + "\n"
                   for s, axis, keep, v, _ in inputs)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--library", action="store_true",
                       help="check and profile public reductions against the export workaround")
    modes.add_argument("--mutations", action="store_true", help="also check six prototype faults")
    args = parser.parse_args()
    source = BENCH / ("ArrayReductionProbe.lpr" if args.library else NAME + ".lpr")
    inputs = list(cases())
    payload = encode(inputs)
    version = subprocess.check_output([args.compiler, "-iV"], text=True).strip()
    print(source.name, "FPC", version, "NumPy", np.__version__)
    for mode, flags in [("checked", ["-Cr", "-Co", "-Ci", "-Sa", "-gh", "-gl"]),
                        ("optimized", ["-O3"])]:
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            exe = compile_probe(args.compiler, folder, source, flags)
            print(mode)
            heap = folder / "heap.log"
            output = subprocess.check_output([exe], input=payload, cwd=tmp, text=True,
                                             env=dict(os.environ, HEAPTRC=f"log={heap}"), timeout=120)
            verify(output, inputs, library=args.library)
            if mode == "checked":
                leaks = re.findall(r"(?m)^\s*(\d+) unfreed memory blocks\s*:\s*(\d+)", heap.read_text())
                if leaks != [("0", "0")]:
                    raise ValueError(("heap trace", leaks))
                print("Zero unfreed blocks")
            elif args.library:
                benchmark = compile_probe(args.compiler, folder, BENCH / (NAME + ".lpr"), flags)
                profile(benchmark, library=True)
            else:
                profile(exe)
    if args.mutations:
        check_faults(args.compiler)


if __name__ == "__main__":
    main()
