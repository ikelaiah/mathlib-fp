"""Compare public axis permutations with coordinate indexing and NumPy."""
import argparse
import itertools
import math
import os
from pathlib import Path
import re
import statistics
import subprocess
import tempfile

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
BENCH = ROOT / "benchmarks"
SPECIAL = (0, 1 << 63, 0x7FF0000000000000, 0xFFF0000000000000,
           0x7FF8000000000042, 0xFFF8000000000001, 0x7FF0000000000001,
           1, 0x7FEFFFFFFFFFFFFF)


def cases():
    for rank in range(5):
        for dims in itertools.product(range(4), repeat=rank):
            for order in itertools.permutations(range(rank)):
                yield dims, order
    yield (2, 3, 4), (2, 0, 1)
    yield (2, 3, 5, 7, 11), (3, 4, 2, 0, 1)
    yield (2,) + (1,) * 30 + (3,), (31, *range(31))
    for order in ((0,), (0, 1, 2), (1, 1), (-1, 0), (0, 2)):
        yield (2, 3), order
        yield (0, 3), order
    yield (), (0,)


def reference(shape, order, values):
    if sorted(order) != list(range(len(shape))):
        return ["invalid"]
    a = np.array(values, dtype=np.uint64).reshape(shape)
    b = a.transpose(order)
    out = tuple(shape[i] for i in order)
    source = dict(zip(itertools.product(*map(range, shape)), values))
    coords = itertools.product(*map(range, out))
    expected = [source[tuple(index[order.index(i)] for i in range(len(order)))]
                for index in coords]
    if b.shape != out or b.ravel().tolist() != expected:
        raise ValueError("coordinate and NumPy references disagree")
    return [str(len(out)), *map(str, out), *(f"{v:016X}" for v in expected)]


def fixtures():
    payload, results = [], []
    for shape, order in cases():
        n = math.prod(shape)
        values = [SPECIAL[i] if i < len(SPECIAL) else 0x3FF0000000000000 + i
                  for i in range(n)]
        payload.append(" ".join(map(str, (len(shape), len(order), n, *shape, *order))))
        payload.extend(f"{v:016X}" for v in values)
        results.append((shape, order, reference(shape, order, values)))
    return "\n".join(payload) + "\n", results


def profile(exe):
    groups = {}
    output = subprocess.check_output([exe, "--profile"], text=True, timeout=240)
    for row in output.splitlines():
        samples, axes, method, peak, calls, elapsed = row.split()
        key = (samples, axes, method)
        groups.setdefault(key, []).append((int(peak), int(calls), float(elapsed)))
    if len(groups) != 22 or any(len(rows) != 5 for rows in groups.values()):
        raise ValueError("missing timing samples")
    print("samples order path peak_bytes calls median_ms min_ms max_ms")
    for key, rows in groups.items():
        peaks, calls, times = zip(*rows)
        print(*key, max(peaks), max(calls),
              *(f"{f(times):.4f}" for f in (statistics.median, min, max)))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--src", type=Path, default=ROOT / "src")
    args = parser.parse_args()
    payload, cases_and_results = fixtures()
    print("FPC", subprocess.check_output([args.compiler, "-iV"], text=True).strip(),
          "NumPy", np.__version__)
    for mode, flags in (("checked", ["-Cr", "-Co", "-Ci", "-Sa", "-gl", "-gh"]),
                        ("optimized", ["-O3"])):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            log = subprocess.run([args.compiler, "-B", "-FcUTF8", *flags,
                                  f"-Fu{args.src.resolve()}", f"-Fu{ROOT / 'src'}",
                                  f"-Fu{BENCH}", "-FU.", "-FE.", BENCH / "AxisPermutationProbe.lpr"],
                                 cwd=tmp, stdout=subprocess.PIPE, text=True, timeout=120)
            if log.returncode:
                raise RuntimeError(log.stdout)
            exe = folder / ("AxisPermutationProbe.exe" if os.name == "nt" else "AxisPermutationProbe")
            heap = folder / "heap.log"
            lines = subprocess.check_output([exe], cwd=tmp, input=payload, text=True,
                                            env=dict(os.environ, HEAPTRC=f"log={heap}"),
                                            timeout=180).splitlines()
            valid = rejected = words = 0
            for line, (shape, order, expected) in zip(lines, cases_and_results, strict=True):
                if line.split() != expected:
                    raise ValueError((shape, order, line[:160], expected[:10]))
                if expected == ["invalid"]:
                    rejected += 1
                else:
                    valid += 1
                    words += math.prod(shape)
            print(mode, valid, "valid,", rejected, "rejected,", words, "binary64 words")
            if mode == "checked":
                if re.findall(r"(?m)^\s*(\d+) unfreed memory blocks\s*:\s*(\d+)",
                              heap.read_text()) != [("0", "0")]:
                    raise ValueError("heap trace")
                print("Zero unfreed blocks")
            else:
                profile(exe)


if __name__ == "__main__":
    main()
