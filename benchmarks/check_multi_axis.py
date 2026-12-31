"""Check the prototype or public multi-axis API against coordinate groups, NumPy and 2.28."""
import argparse
import math
import os
import re
import statistics
import struct
import subprocess
import tempfile
from collections import defaultdict
from decimal import Decimal, localcontext
from fractions import Fraction
from itertools import combinations, product
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
SRC = HERE.parent / "src"
UNIT = "AlgebraLib.NDArrays.pas"
NAME = "MultiAxisFeasibility"
FIELDS = ("sum", "mean", "var", "var1", "std", "std1")
MODES = {"checked": ["-Cr", "-Co", "-Ci", "-Sa", "-gl", "-gh"], "optimized": ["-O3"]}


def replace_once(text, old, new):
    if text.count(old) != 1:
        raise ValueError(f"Expected one occurrence of {old!r}")
    return text.replace(old, new)


def compile_probe(folder, compiler, flags, fault=None, library=False):
    if library:
        flags = [*flags, "-dPUBLIC_API"]
    else:
        # Only the throwaway unit gains access to the immutable value buffer.
        unit = (SRC / UNIT).read_text()
        impl = (HERE / "MultiAxisPrototype.inc").read_text()
        if fault:
            impl = replace_once(impl, *fault)
        marker = "    function PermuteAxes("
        unit = replace_once(unit, marker, """    function ProbeReduce(const Axes: array of SizeInt;
      Keep: Boolean; Operation: SizeInt): TDoubleNDArray;
""" + marker)
        (folder / UNIT).write_text(replace_once(unit, "\nend.\n", "\n" + impl + "\nend.\n"))
    build = subprocess.run([compiler, "-B", "-FcUTF8", *flags, "-Fu.", f"-Fu{SRC}",
                            f"-Fu{HERE}", "-FU.", "-FE.", HERE / (NAME + ".lpr")],
                           cwd=folder, text=True, stdout=subprocess.PIPE, timeout=120)
    if build.returncode:
        raise RuntimeError(build.stdout)
    return folder / (NAME + (".exe" if os.name == "nt" else ""))


def profile(exe):
    result = subprocess.check_output([exe, "--profile"], cwd=exe.parent,
                                     text=True, timeout=360)
    rows = defaultdict(list)
    allocations = {}
    for line in result.splitlines():
        sep, trials, count, size, field, method, peak, calls, ms = line.split()
        key = (sep, int(trials), int(count), int(size), field, method)
        rows[key].append(float(ms))
        if allocations.setdefault(key, (peak, calls)) != (peak, calls):
            raise ValueError(("variable storage", key))
    if len(rows) != 98:
        raise ValueError("Missing profiles")
    print("layout trials groups samples op method bytes calls median_ms min_ms max_ms")
    bounds = {}
    for key, times in rows.items():
        sep, trials, count, size, field, method = key
        if len(times) != 5 or not all(math.isfinite(t) and t > 0 for t in times):
            raise ValueError(("invalid timing batches", key, times))
        peak, calls = allocations[key]
        if method == "direct":
            overhead = (int(peak) - 8 * count, calls)
            if bounds.setdefault((sep, field), overhead) != overhead:
                raise ValueError(("storage scales with groups/input", key, overhead))
        print("separated" if sep == "1" else "adjacent", trials, count, size, field, method,
              peak, calls, *(f"{t:.4f}" for t in (statistics.median(times), min(times), max(times))))


def regular(shape, axes):
    values = [float((i * 37 + 13) % 101 - 50) for i in range(math.prod(shape))]
    return "grid", shape, axes, values


# Separated reductions exercise the new path even for the small fault witnesses.
TRIAL = ("trial", (2, 3, 2), (0, 2), [2, 8, 2, 5, 1.5, 3, 14, 20, 8, 11, 4.5, 6])
CANCEL = ("cancellation", (2, 1, 2), (0, 2), [1e16, 1, -1e16, 0])
RETAINED = regular((2, 2, 3, 2), (0, 3))
STRESS = {
    "rounded-center": [1e16, 1e16 + 2],
    "large-offset": [1e12 + (i % 7) / 1024 for i in range(4096)],
    "tiny-spread": [1e-150, 2e-150, 3e-150, 4e-150],
    "variance-underflow": [-1e-200, 1e-200],
    "large-spread": [-1e140, 1e140],
    "variance-overflow": [-1e200, 1e200],
    "sum-overflow": [1.5e308, 1.5e308],
    "sample-deviation-overflow": [-1.5e308, 1.5e308],
    "constant": [0.1] * 1024,
}


def cases(high):
    for rank in range(1, 5):
        for shape in product(range(4), repeat=rank):
            for n in range(1, rank + 1):
                for axes in combinations(range(rank), n):
                    yield regular(shape, axes)
    yield regular((2, 3, 5, 7, 4), (4, 0, 2))
    yield regular((2, 3, 2, 4, 3, 5), (0, 2, 3))
    yield regular((2,) + (1,) * 29 + (3, 4), (31, 0, 16))
    yield TRIAL
    yield CANCEL
    for label, values in STRESS.items():
        yield label, (2, 1, len(values) // 2), (0, 2), values
    for shape in [(2, 2, 3), (2, 0, 3)]:
        for axes in [(), (0, 0), (-1, 1), (0, 3), (0, 1, 2, 2)]:
            yield "reject", shape, axes, [1] * math.prod(shape)
    yield "reject", (), (), [1]
    yield "reject", (), (0,), [1]
    yield "reject", (), (0, 1), None
    for x in [math.nan, math.inf, -math.inf]:
        yield "reject", (2, 2, 2), (0, 2), [1] * 7 + [x]
    yield "reject", (0, 1, high // 8 + 1), (0, 1), []
    yield "reject", (high, 0, high, 2), (1, 3), []
    yield "empty", (high, 0, high, 2), (0, 2), []
    yield "empty", (high, 0, high, 2), (1, 0, 2), []


def rational_stats(group):
    """One population and sample calculation over the exact input words."""
    n = len(group)
    if not n:
        return [0.0] + [None] * 5
    total = sum(group)
    center = total / n
    squares = sum((x - center) ** 2 for x in group)
    variances = [squares / n, squares / (n - 1) if n > 1 else None]

    def rounded(x, root=False):
        if x is None:
            return None
        if root:
            # Take the root before rounding a potentially out-of-range variance.
            with localcontext() as context:
                context.prec = 80
                x = (Decimal(x.numerator) / Decimal(x.denominator)).sqrt()
        try:
            value = float(x)
        except OverflowError:
            return None
        return value if math.isfinite(value) else None

    return [rounded(x) for x in [total, center, *variances]] + [
        rounded(x, True) for x in variances]


def references(case):
    label, shape, axes, values = case
    if label == "reject":
        return [None] * 12
    retained = [i for i in range(len(shape)) if i not in axes]
    small = tuple(shape[i] for i in retained)
    kept = tuple(1 if i in axes else s for i, s in enumerate(shape))
    groups = {}
    if math.prod(small):
        groups = {coord: [] for coord in product(*map(range, small))}
    if values:
        for coord, x in zip(product(*map(range, shape)), values, strict=True):
            groups[tuple(coord[i] for i in retained)].append(Fraction(x))
    rows = [rational_stats(g) for g in groups.values()]
    result = []
    for keep, out in enumerate([small, kept]):
        for op in range(6):
            ref = [row[op] for row in rows]
            if None in ref:
                result.append(None)
                continue
            numpy = None
            if label in ("grid", "trial"):
                a = np.asarray(values, dtype=np.float64).reshape(shape)
                func = (np.sum, np.mean, np.var, np.var, np.std, np.std)[op]
                opts = {"ddof": op % 2} if op >= 2 else {}
                # With no output groups, check shape via sum. Asking NumPy
                # for an undefined divisor would only produce warnings.
                if not rows:
                    func, opts = np.sum, {}
                b = func(a, axis=axes, keepdims=bool(keep), **opts)
                if b.shape != out:
                    raise AssertionError((shape, axes, out, b.shape))
                numpy = b.ravel().tolist()
            result.append((out, ref, numpy))
    return result


def payload(fixtures):
    lines = []
    for label, shape, axes, values in fixtures:
        n = -1 if values is None else len(values)
        lines.append(" ".join(map(str, [len(shape), len(axes), n, *shape, *axes])))
        lines.extend(struct.pack(">d", x).hex() for x in values or [])
    return "\n".join(lines) + "\n"


def execute(exe, data, checked, fault=False):
    heap = exe.parent / "heap.log"
    output = subprocess.check_output([exe] + (["--fault"] if fault else []),
                                     cwd=exe.parent, input=data, text=True,
                                     env=dict(os.environ, HEAPTRC=f"log={heap}"), timeout=180)
    if checked and re.findall(r"(?m)^\s*(\d+) unfreed memory blocks\s*:\s*(\d+)",
                              heap.read_text()) != [("0", "0")]:
        raise ValueError("Heap trace did not report zero unfreed blocks")
    return output.splitlines()


class Mismatch(Exception):
    pass


def compare(line, expected, exact=False):
    if expected is None:
        if line != "error":
            raise Mismatch("missing ENDArrayError")
        return 0, 0, 0
    if line == "error":
        raise Mismatch("unexpected ENDArrayError")
    shape, ref, numpy = expected
    fields = line.split()
    rank = int(fields[0])
    if rank != len(shape) or tuple(map(int, fields[1:1 + rank])) != shape:
        raise Mismatch("shape")
    words = fields[rank + 1:]
    if len(words) != len(ref):
        raise Mismatch("count")
    scaled = relative = np_error = 0
    for i, (word, want) in enumerate(zip(words, ref)):
        value, = struct.unpack(">d", bytes.fromhex(word))
        delta = abs(value - want)
        scaled = max(scaled, delta / max(1, abs(want)))
        if want:
            relative = max(relative, delta / abs(want))
        if numpy is not None:
            np_error = max(np_error, abs(value - numpy[i]) / max(1, abs(numpy[i])))
        if (not math.isfinite(value) or ((exact or want == 0) and value != want)
                or max(scaled, relative, np_error) > 1e-12):
            raise Mismatch(f"element {i} got {value}, expected {want}")
    return scaled, relative, np_error


def verify(lines, fixtures, oracle):
    if len(lines) != 12 * len(fixtures):
        raise ValueError("Incorrect number of responses")
    rejected = numbers = numpy_values = 0
    maxima = [0.0] * 3
    for i, (case, refs) in enumerate(zip(fixtures, oracle, strict=True)):
        label, shape, axes, _ = case
        for j, expected in enumerate(refs):
            field = FIELDS[j % 6]
            exact = label == "trial" or field == "sum"
            try:
                errors = compare(lines[12 * i + j], expected, exact)
            except Mismatch as e:
                raise ValueError((label, shape, axes, field, "keep", j // 6, str(e))) from e
            maxima = list(map(max, maxima, errors))
            if expected is None:
                rejected += 1
            else:
                numbers += len(expected[1])
                if expected[2] is not None:
                    numpy_values += len(expected[2])
    print(len(lines), "responses,", rejected, "expected errors,", numbers,
          "values,", numpy_values, "NumPy comparisons")
    print("Max scaled, relative, NumPy scaled errors:", *maxima)


# The trial-averaging mutant is specific to the witness shape. Each fault
# must compile and fail the intended comparison, without relying on a crash.
FAULTS = {
    "outer-stride": (TRIAL, 0, "element", "Stride[I] := Step;",
                     "if I <> First then Stride[I] := Step;"),
    "retained-order": (RETAINED, 1, "shape", "ShapeOut[J] := FShape[I];",
                       "ShapeOut[High(ShapeOut) - J] := FShape[I];"),
    "trial-averaging": (TRIAL, 2, "element", "  RequireValid;",
                        "  RequireValid;\n  if (Operation = 2) and not Keep then "
                        "Exit(PopulationVariance(2).Mean(0));"),
    "sample-divisor": (TRIAL, 3, "element", "(N - Ord(Sample));", "N;"),
    "compensation": (CANCEL, 0, "element", "X := Total + Extra;", "X := Total;"),
}


def mutations(compiler, flags, checked):
    for name, (case, index, symptom, old, new) in FAULTS.items():
        with tempfile.TemporaryDirectory() as tmp:
            exe = compile_probe(Path(tmp), compiler, flags, (old, new))
            lines = execute(exe, payload([case]), checked, fault=True)
            try:
                compare(lines[index], references(case)[index])
            except Mismatch as error:
                if not str(error).startswith(symptom):
                    raise
                print(name, FIELDS[index], "detected:", error)
            else:
                raise ValueError(f"Surviving fault: {name}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--mutations", action="store_true")
    parser.add_argument("--skip-profile", action="store_true")
    parser.add_argument("--library", action="store_true", help="test the public overloads")
    args = parser.parse_args()
    if args.library and args.mutations:
        parser.error("Use tools/check_multi_axis_mutations.py for public API faults")
    version, cpu = [subprocess.check_output([args.compiler, "-i" + flag], text=True).strip()
                    for flag in ("V", "TP")]
    high = (1 << (63 if "64" in cpu else 31)) - 1
    fixtures = list(cases(high))
    if sum(c[0] == "grid" and len(c[1]) <= 4 for c in fixtures) != 4340:
        raise ValueError("Incomplete rank 1–4 grid")
    print("FPC", version, cpu, "NumPy", np.__version__, "cases", len(fixtures))
    data = payload(fixtures)
    oracle = [references(case) for case in fixtures]
    for mode, flags in MODES.items():
        print(mode, *flags)
        with tempfile.TemporaryDirectory() as tmp:
            exe = compile_probe(Path(tmp), args.compiler, flags, library=args.library)
            verify(execute(exe, data, mode == "checked"), fixtures, oracle)
            if mode == "checked":
                print("Zero unfreed blocks")
            if args.mutations:
                mutations(args.compiler, flags, mode == "checked")
            if mode == "optimized" and not args.skip_profile:
                profile(exe)


if __name__ == "__main__":
    main()
