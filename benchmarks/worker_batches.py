"""Time complete AVX2 product batches against the fastest existing call."""
import argparse
import csv
import itertools
import math
from pathlib import Path
from statistics import median
import tempfile

from worker_study import BENCH, KERNEL, ROOT, SRC, execute, instrument

SHAPES = ("127x129x65", "128x128x128")
LENGTHS = (1, 8, 64)
COLUMNS = "run,shape,count,sample,serial,fresh1,fresh2,fresh4,fresh8,team2,team4,team8"


def analyze(path):
    with path.open(newline="") as f:
        rows = csv.reader(f)
        if next(rows) != COLUMNS.split(","):
            raise ValueError("Wrong batch format")
        expected = set(itertools.product(range(1, 4), SHAPES, LENGTHS, range(1, 4)))
        panel = {}
        for run, shape, count, sample, *times in rows:
            key = int(run), shape, int(count), int(sample)
            values = list(map(float, times))
            if key not in expected or len(values) != 8 or not all(
                    math.isfinite(v) and v > 0 for v in values):
                raise ValueError(key)
            expected.remove(key)
            panel[key] = values
        if expected:
            raise ValueError("Incomplete batches")
    passes = set()
    for shape, count in itertools.product(SHAPES, LENGTHS):
        runs = []
        for run in range(1, 4):
            samples = [panel[run, shape, count, i] for i in range(1, 4)]
            times = list(map(median, zip(*samples)))
            runs.append([min(times[:5]), *times[5:]])
        print(path.stem, shape, count, "best existing, retained 2/4/8 ms",
              *(f"{median(t):.3f}" for t in zip(*runs)))
        if count == 64:
            for i, workers in enumerate((2, 4, 8), 1):
                if sum(r[i] < r[0] for r in runs) >= 2:
                    passes.add((shape, workers))
    return passes


def measure(args):
    args.out.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=args.out.parent) as temp:
        work = Path(temp).resolve()
        flags = []
        if args.prototype:
            (work / KERNEL).write_text(instrument((SRC / KERNEL).read_text()))
            flags = ["-dSTUDY_TEAM", f"-Fu{work}"]
        execute([args.compiler, "-B", "-O3", "-FcUTF8", "-dMFP_DENSE_AVX2", *flags,
                 f"-Fu{SRC}", f"-Fi{SRC}", f"-Fu{BENCH}", f"-FU{work}", f"-FE{work}",
                 str(BENCH / "WorkerBatches.lpr")])
        exe = work / ("WorkerBatches.exe" if (work / "WorkerBatches.exe").exists()
                      else "WorkerBatches")
        print(execute([exe, "0"]))
        data = [execute([exe, str(i)]) for i in range(1, 4)]
        args.out.write_bytes(("\n".join([COLUMNS, *data]) + "\n").encode("ascii"))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--prototype", action="store_true")
    parser.add_argument("--out", type=Path, default=ROOT / "build-temp/workers/samples.csv")
    parser.add_argument("--read", type=Path, nargs="+")
    args = parser.parse_args()
    if not args.read:
        measure(args)
    print("Common 64-product wins", sorted(set.intersection(
        *(analyze(path) for path in args.read or [args.out]))))
