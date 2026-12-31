"""Compare the Pascal array implementation to NumPy. Optional engineering check."""

import argparse
from itertools import product
from pathlib import Path
import subprocess
import tempfile

import numpy as np

ROOT = Path(__file__).resolve().parents[1]


def values(shape, denominator):
    n = int(np.prod(shape, dtype=np.int64))
    return ((np.arange(n, dtype=np.float64) % 23 - 9) / denominator).reshape(shape)


def cases():
    shapes = [s for rank in range(4) for s in product(range(4), repeat=rank)]
    yield from product(shapes, repeat=2)
    yield (2, 1, 3, 1, 4), (1, 5, 1, 2, 1)
    yield (2, 1, 3, 4), (3, 1)
    yield (1,) * 31 + (2,), (3, 1)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    args = parser.parse_args()
    lines = [" ".join(map(str, (len(a), *a, len(b), *b))) for a, b in cases()]
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run([args.compiler, "-B", "-O2", "-Cr", "-Co", "-FcUTF8",
                        f"-Fu{ROOT / 'src'}", f"-FU{tmp}", f"-FE{tmp}",
                        str(ROOT / "benchmarks/NDArrayProbe.lpr")], cwd=tmp, check=True)
        [exe] = [p for p in Path(tmp).iterdir() if p.name in ("NDArrayProbe", "NDArrayProbe.exe")]
        output = subprocess.check_output([exe], input="\n".join(lines) + "\n",
                                         cwd=tmp, text=True, timeout=120)
    rows = iter(output.splitlines())
    valid = rejected = checked = 0
    peak = 0.0
    for a, b in cases():
        left, right = values(a, 7), values(b, 11)
        try:
            shape = np.broadcast_shapes(a, b)
        except ValueError:
            if next(rows) != "incompatible":
                raise ValueError(f"Accepted incompatible shapes {a}, {b}")
            rejected += 1
            continue
        valid += 1
        for operation in (np.add, np.subtract, np.multiply):
            fields = next(rows).split()
            rank = int(fields[0])
            if tuple(map(int, fields[1:1 + rank])) != shape:
                raise ValueError(f"Wrong result shape for {a}, {b}")
            actual = np.array(fields[1 + rank:], dtype=np.float64)
            expected = operation(left, right).ravel()
            if actual.shape != expected.shape or not np.isfinite(actual).all():
                raise ValueError(f"Invalid output for {operation.__name__} {a}, {b}")
            error = np.abs(actual - expected) / np.maximum(1.0, np.abs(expected))
            peak = max(peak, float(error.max(initial=0)))
            checked += actual.size
            if peak > 1e-12:
                raise ValueError(f"{operation.__name__} {a}, {b} error {peak}")
    if next(rows, None) is not None:
        raise ValueError("Unexpected extra output")
    print(f"NumPy {np.__version__}: {valid} valid, {rejected} incompatible, "
          f"{checked} results, maximum scaled error {peak:.4g}")


if __name__ == "__main__":
    main()
