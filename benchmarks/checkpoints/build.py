"""Build the probe against the current library, isolated from prototype units."""
from pathlib import Path
import os
import subprocess

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]


def build(compiler, out, checked):
    out.mkdir(exist_ok=True, parents=True)
    flags = ["-Cr", "-Co", "-Ci", "-Ct", "-Sa", "-gh", "-gl"] if checked else ["-O3"]
    command = [compiler, "-B", "-FcUTF8", *flags, "-Fusrc",
               f"-FU{out}", f"-FE{out}", HERE / "CheckpointProbe.lpr"]
    with (out / "build.log").open("w") as log:
        result = subprocess.run(command, cwd=ROOT, stdout=log, stderr=subprocess.STDOUT)
    if result.returncode:
        raise RuntimeError((out / "build.log").read_text(errors="replace")[-2000:])
    return out / ("CheckpointProbe.exe" if os.name == "nt" else "CheckpointProbe")
