"""Build the probe against the current library, isolated from prototype units."""
from pathlib import Path
import os
import subprocess

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]


def build(compiler, out, checked):
    out.mkdir(exist_ok=True, parents=True)
    flags = ["-Cr", "-Co", "-Ci", "-Ct", "-Sa", "-gh", "-gl"] if checked else ["-O3"]
    command = [compiler, "-B", "-FcUTF8", *flags, "-Fusrc", "-Fubenchmarks",
               f"-FU{out}", f"-FE{out}", HERE / "CheckpointProbe.lpr"]
    with (out / "build.log").open("w") as log:
        result = subprocess.run(command, cwd=ROOT, stdout=log, stderr=subprocess.STDOUT)
    if result.returncode:
        raise RuntimeError((out / "build.log").read_text(errors="replace")[-2000:])
    return out / ("CheckpointProbe.exe" if os.name == "nt" else "CheckpointProbe")


def build_legacy_reader(compiler, out):
    """Recover the exact previous model unit offline from the additive change."""
    import hashlib

    # git show v2.23.0:src/InterchangeLib.Models.pas | sha256sum
    digest = "9f7ddfe5d5231911e77a811d508b348e3c958c81af9b16f388322ae39cb7efaf"
    unit = "InterchangeLib.Models.pas"
    source = (ROOT / "src" / unit).read_text(encoding="utf-8")
    # Drop only the new interface, enum entries and implementation block.
    # Never compile a different reader, even if the current adapters change.
    for start, end in (
        ("{ Save one checkpoint", "function SummarizeCubicSpline"),
        (",\n    mkStreamingSOS=7", ");"),
        ("const\n  { ReadEnvelope and the byte offsets", "function SummarizeCubicSpline"),
    ):
        left = source.index(start)
        source = source[:left] + source[source.index(end, left):]
    data = source.encode("utf-8")
    if hashlib.sha256(data).hexdigest() != digest:
        raise ValueError("Legacy adapter differs from the tagged 2.23.0 source")
    out.mkdir(parents=True, exist_ok=True)
    (out / unit).write_bytes(data)
    (out / "LegacyReader.lpr").write_bytes((HERE / "LegacyReader.lpr").read_bytes())
    command = [compiler, "-B", "-O3", "-FcUTF8", "-Fu.", f"-Fu{ROOT / 'src'}",
               "-FU.", "-FE.", "LegacyReader.lpr"]
    with (out / "build.log").open("w") as log:
        subprocess.run(command, cwd=out, check=True, stdout=log, stderr=subprocess.STDOUT)
    return out / ("LegacyReader.exe" if os.name == "nt" else "LegacyReader")
