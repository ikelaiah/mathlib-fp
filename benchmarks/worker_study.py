"""Build a disposable dense-kernel unit with a second dispatch path."""
import argparse
import csv
import itertools
import math
import os
import re
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
BENCH = ROOT / "benchmarks"
SRC = ROOT / "src"
KERNEL = "AlgebraLib.DenseKernels.pas"
SHAPES = ("32x32x32", "64x64x64", "127x129x65", "128x128x128", "256x256x256")
COUNTS = (1, 2, 4, 8)
BUILDS = ("portable", "avx2")
HEADER = "build,run,shape,requested,active,sample,serial_ms,fresh_ms,reused_ms,setup_ms,close_ms"
ADAPTER = """
procedure StudyPartition(Context: Pointer; Index: SizeInt);
var
  P: PRowPartition;
begin
  P := PRowPartition(Context) + Index;
  if Index <> 0 then LoadCallerFPUState(P);
  P^.Kernel(P^.Context, P^.RowStart, P^.RowEnd);
end;

"""
DISPATCH = """  if ActiveTeam <> nil then
  begin
    ActiveTeam.Dispatch(Workers, @StudyPartition, @Partitions[0]);
    Exit;
  end;
"""


def instrument(source):
    for marker, insert in (
        ("implementation\n", "implementation\n\nuses WorkerStudyTeam;\n"),
        ("procedure RunRowPartitions(", ADAPTER + "procedure RunRowPartitions("),
        ("  try\n    for W := 1 to Workers - 1 do\n",
         DISPATCH + "  try\n    for W := 1 to Workers - 1 do\n"),
    ):
        if source.count(marker) != 1:
            raise ValueError(f"Recheck study hook at {marker!r}")
        source = source.replace(marker, insert)
    return source


def execute(args, heap_log=None):
    env = os.environ.copy()
    if heap_log:
        env["HEAPTRC"] = f"log={heap_log}"
    result = subprocess.run(args, cwd=ROOT, env=env, text=True, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, timeout=180)
    if result.returncode or re.search(r"^[1-9][0-9]* unfreed memory blocks", result.stdout, re.M):
        raise RuntimeError(result.stdout[-2500:])
    return result.stdout.strip()


def validate(rows):
    keys = set(itertools.product(BUILDS, range(1, 4), SHAPES, COUNTS, range(8)))
    for row in rows:
        build, run, shape, requested, active, sample, *values = row
        key = build, int(run), shape, int(requested), int(sample)
        if key not in keys:
            raise ValueError(f"Unexpected sample {row}")
        keys.remove(key)
        capacity = math.prod(map(int, shape.split("x"))) // 131072
        if int(active) != max(1, min(int(requested), capacity)):
            raise ValueError(f"Unexpected active count {row}")
        if len(values) != 5 or (int(sample) and values[3:] != ["", ""]):
            raise ValueError(f"Invalid timing columns {row}")
        for i, value in enumerate(values[:3] if int(sample) else values):
            t = float(value)
            if not math.isfinite(t) or t < 0 or (i < 3 and not t):
                raise ValueError(f"Invalid timing {row}")
    if keys:
        raise ValueError(f"Missing {len(keys)} samples")


def study(compiler, out):
    for flag, expected in (("-iV", "3.2.2"), ("-iTP", "x86_64")):
        if execute([compiler, flag]) != expected:
            raise RuntimeError(f"Expected {expected}")
    out.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=out.parent) as temp:
        work = Path(temp).resolve()
        (work / KERNEL).write_text(instrument((SRC / KERNEL).read_text()))
        builds = {}
        for build, checked in itertools.product(BUILDS, (True, False)):
            target = work / (build + ("-checked" if checked else ""))
            target.mkdir()
            flags = ["-O2", "-gh", "-gl", "-Cr", "-Co", "-Ci", "-Sa"] if checked else ["-O3"]
            if build == "avx2":
                flags.append("-dMFP_DENSE_AVX2")
            execute([compiler, "-B", "-FcUTF8", *flags, f"-Fu{work}", f"-Fu{SRC}",
                     f"-Fi{SRC}", f"-Fu{BENCH}", f"-FU{target}", f"-FE{target}",
                     str(BENCH / "WorkerReuse.lpr")])
            exe = target / ("WorkerReuse.exe" if os.name == "nt" else "WorkerReuse")
            heap_log = target / "heap.log" if checked else None
            result = execute([exe, "0"], heap_log)
            if not result.startswith("PASS " + build):
                raise RuntimeError(result)
            if checked:
                heap = heap_log.read_text(errors="replace")
                if re.findall(r"(?m)^\s*(\d+) unfreed memory blocks\s*:\s*(\d+)", heap) != [("0", "0")]:
                    raise RuntimeError(heap[-1500:])
            print(target.name, result.splitlines()[0], flush=True)
            if not checked:
                builds[build] = exe
        rows = []
        for run in range(1, 4):
            for build in (BUILDS if run % 2 else reversed(BUILDS)):
                print("Timing", run, build, flush=True)
                rows.extend(csv.reader(execute([builds[build], str(run)]).splitlines()))
        validate(rows)
        with out.open("w", newline="") as stream:
            stream.write(HEADER + "\n")
            csv.writer(stream, lineterminator="\n").writerows(rows)
        print("Verified", len(rows), "paired samples", out)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--out", type=Path, default=ROOT / "build-temp/workers/samples.csv")
    args = parser.parse_args()
    study(args.compiler, args.out)
