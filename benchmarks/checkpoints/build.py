"""Stage throwaway copies of the two units, leaving the library unchanged."""
from pathlib import Path
import os
import subprocess

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]


def stage(out, name, include):
    source = (ROOT / "src" / name).read_text(encoding="utf-8-sig")
    if name == "InterchangeLib.Models.pas":
        assert source.count("mkPLSPrediction=6);") == 1
        source = source.replace("mkPLSPrediction=6);",
                                "mkPLSPrediction=6,mkStreamingSOS=7,mkResampler=8);")
    interface, implementation = source.rstrip().split("\nimplementation\n")
    assert implementation.endswith("\nend.")
    hook = "{$I " + include + "}"
    (out / name).write_text(
        interface + "\n{$define PROBE_INTERFACE}\n" + hook +
        "\n{$undef PROBE_INTERFACE}\nimplementation\n" +
        implementation[:-4] + hook + "\nend.\n", encoding="utf-8")


def build(compiler, out, checked):
    out.mkdir(exist_ok=True, parents=True)
    stage(out, "EngineeringLib.DSP.pas", "CheckpointState.inc")
    stage(out, "InterchangeLib.Models.pas", "CheckpointModels.inc")
    flags = ["-Cr", "-Co", "-Ci", "-Ct", "-Sa", "-gh", "-gl"] if checked else ["-O3"]
    command = [compiler, "-B", "-FcUTF8", *flags, f"-Fu{out}", "-Fusrc",
               f"-Fi{HERE}", f"-FU{out}", f"-FE{out}", HERE / "CheckpointProbe.lpr"]
    with (out / "build.log").open("w") as log:
        result = subprocess.run(command, cwd=ROOT, stdout=log, stderr=subprocess.STDOUT)
    if result.returncode:
        raise RuntimeError((out / "build.log").read_text(errors="replace")[-2000:])
    return out / ("CheckpointProbe.exe" if os.name == "nt" else "CheckpointProbe")
