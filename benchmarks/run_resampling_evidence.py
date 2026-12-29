"""Exercise the public resampler and record platform-specific timing evidence."""
import argparse
import hashlib
import os
import sys
from pathlib import Path

from run_resampling_feasibility import BENCH, FIXTURE_SHA, ROOT, profile, run


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--work-dir", type=Path, default=ROOT / "build-temp/resampling-evidence")
    args = parser.parse_args()
    out = args.work_dir.resolve()
    out.mkdir(parents=True, exist_ok=True)
    fixture = out / "reference.txt"
    for _ in range(2):
        run([sys.executable, ROOT / "tools/generate_resampling_reference.py", fixture])
        if hashlib.sha256(fixture.read_bytes()).hexdigest() != FIXTURE_SHA:
            raise ValueError("decimal fixture changed")
    print("Verified two independent generations", FIXTURE_SHA, flush=True)

    def build(name):
        run([args.compiler, "-B", "-FcUTF8", "-O3", "-Fusrc", "-Fubenchmarks",
             f"-FU{out}", f"-FE{out}", BENCH / (name + ".lpr")], log=out / (name + ".log"))
        return out / (name + (".exe" if os.name == "nt" else ""))

    print(run([build("ResamplingReferenceCheck"), fixture]), flush=True)
    exe = build("ResamplingEvidence")
    print(run([exe]), flush=True)
    if profile(exe, 100) != profile(exe, 10000):
        raise ValueError("storage grew with duration")
    print("Resampling evidence passed")


if __name__ == "__main__":
    main()
