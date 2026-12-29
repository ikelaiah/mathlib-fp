"""Run the 2.23 feasibility gates without installing a library or changing src."""
import argparse
import hashlib
import os
import re
import statistics
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BENCH = ROOT / "benchmarks"
FIXTURE_SHA = "416d8024c8faf5fe248622a7d2c3c2657a14c9d25ee862bc0256c9e06b62cf85"
# A mutation must compile and trip the named assertion, not crash or time out.
FAULTS = [
    ("cutoff", "16 * R", "8 * R", "reference taps"),
    ("gain", "Result.H[I] * Result.P", "Result.H[I]", "reference taps"),
    ("phase", "Evaluate(X, I, Skip)", "Evaluate(X, I, (Skip + 1) mod P)", "reference sample"),
    ("rounding", "Whole := N div Q;", "if N > 0 then Offset := 0; Whole := N div Q;",
     "partition"),
    ("history", "History := Next;", "History := Copy(History);", "reference sample"),
    ("tail", "Result := (Length(H) - P + Q - 1 - Skip) div Q;", "Result := 0;", "final count"),
    ("repeat", "if Closed then Exit;", "if Closed then Exit(TDoubleArray.Create(0));",
     "duplicate flush"),
    ("rollback", "Count := Preview(Length(X));",
     "Count := Preview(Length(X)); if Length(X) > 0 then Started := True;", "premature commit"),
]


def run(args, *, env=None, log=None, expected=None):
    result = subprocess.run(args, cwd=ROOT, env=env, encoding="utf-8", errors="replace",
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=180)
    if log:
        log.write_text(result.stdout, encoding="utf-8")
    if expected:
        if result.returncode and f"Exception: FAIL: {expected}" in result.stdout:
            return
    elif not result.returncode:
        return result.stdout.strip()
    raise RuntimeError(f"{args[0]} unexpected result {result.returncode}\n{result.stdout[-1800:]}")


def compile_probe(compiler, out, checked=False, mutation=None):
    out.mkdir(parents=True, exist_ok=True)
    flags = ["-Ci", "-Cr", "-Co", "-Ct", "-Sa", "-gh", "-gl"] if checked else ["-O3"]
    program = BENCH / "ResamplingFeasibility.lpr"
    if mutation is not None:
        # Build the mutated unit beside a private copy of the program.
        (out / program.name).write_bytes(program.read_bytes())
        program = out / program.name
        (out / "ResamplingPrototype.pas").write_text(mutation, encoding="utf-8")
    run([compiler, "-B", "-FcUTF8", *flags, "-Fusrc", f"-Fu{out}", "-Fubenchmarks",
         "-Fibenchmarks", f"-FU{out}", f"-FE{out}", program], log=out / "build.log")
    return out / (program.stem + (".exe" if os.name == "nt" else ""))


def profile(exe, count):
    rows = [run([exe, "measure", str(count)]) for _ in range(3)]
    data = [row.split(" ns=") for row in rows]
    if len({header for header, _ in data}) != 1:
        raise RuntimeError(f"inconsistent memory measurements: {rows}")
    medians = [statistics.median(map(float, col)) for col in
               zip(*(times.split("/") for _, times in data))]
    print(data[0][0], "median ns=" + "/".join(f"{v:.1f}" for v in medians))
    return re.search(r"payload=.*? peak=[0-9/]+", data[0][0]).group()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--mutations", action="store_true")
    args = parser.parse_args()
    compiler = args.compiler
    target = run([compiler, "-iTP"]) + "-" + run([compiler, "-iTO"])
    version = run([compiler, "-iV"])
    print(target, "FPC", version, flush=True)
    if version != "3.2.2":
        raise ValueError("expected FPC 3.2.2")
    out = ROOT / "build-temp" / "resampling223" / target
    out.mkdir(parents=True, exist_ok=True)
    files = [out / f"fixtures-{i}.txt" for i in (1, 2)]
    for path in files:
        run([sys.executable, ROOT / "tools/generate_resampling_reference.py", path])
    payload = files[0].read_bytes()
    if payload != files[1].read_bytes() or hashlib.sha256(payload).hexdigest() != FIXTURE_SHA:
        raise ValueError("fixture reproducibility failure")
    print("fixtures x2", FIXTURE_SHA, flush=True)
    for mode in ("checked", "optimized"):
        folder = out / mode
        exe = compile_probe(compiler, folder, mode == "checked")
        heap = folder / "heap.log"
        heap.write_text("")
        output = run([exe, files[0]], env=dict(os.environ, HEAPTRC=f"log={heap}"),
                     log=folder / "control.log")
        if not output.endswith("Resampling feasibility: PASS"):
            raise RuntimeError(output)
        if mode == "checked":
            sums = re.findall(r"(?m)^\s*(\d+) unfreed memory blocks\s*:\s*(\d+)", heap.read_text())
            if sums != [("0", "0")]:
                raise RuntimeError(f"unexpected heap trace {sums}")
            print("checked: PASS, zero leaks")
        else:
            print(output, flush=True)
            if profile(exe, 100) != profile(exe, 10000):
                raise ValueError("storage changed with duration")
    if args.mutations:
        source = (BENCH / "ResamplingPrototype.pas").read_text(encoding="utf-8")
        for name, old, new, reason in FAULTS:
            if source.count(old) != 1:
                raise ValueError(f"{name}: expected one mutation site")
            with tempfile.TemporaryDirectory(dir=out) as tmp:
                exe = compile_probe(compiler, Path(tmp), mutation=source.replace(old, new))
                run([exe, files[0]], log=out / f"{name}.log", expected=reason)
            print(name, "detected", flush=True)
        print(f"faults detected {len(FAULTS)}/{len(FAULTS)}")


if __name__ == "__main__":
    main()
