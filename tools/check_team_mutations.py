"""Check the Double worker team with isolated sources and deterministic faults."""
import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
UNIT = "AlgebraLib.DenseKernels.pas"
TEAM = "AlgebraLib.DenseTeam.inc"

RUNNER = """program TeamCheck;
{$mode objfpc}{$H+}
uses {$ifdef unix}cthreads,{$endif} ConsoleTestRunner, TestDoubleTeam;
begin
  with TTestRunner.Create(nil) do
  try
    Initialize;
    Run;
  finally
    Free;
  end;
end.
"""
STARTUP = """program TeamCheck;
{$mode objfpc}{$H+}
uses {$ifdef unix}cthreads,{$endif} SysUtils, AlgebraLib.DenseMatrices, AlgebraLib.DenseKernels;
var I: Integer;
begin
  for I := 1 to 20 do
    try
      TDenseDoubleTeam.Create(4).Free;
      raise Exception.Create('startup failure ignored');
    except
      on E: EDenseMatrixError do
        if Pos('Cannot start', E.Message) = 0 then raise;
    end;
  WriteLn('partial startup: clean');
end.
"""
FAULTS = [
    ("lost row", TEAM, "First := Part^.RowStart;", "First := Part^.RowStart + 1;",
     "TestRepeatedProducts"),
    ("stale rounding", TEAM, "if Part^.Started then LoadCallerFPUState(Part);",
     "", "TestRepeatedProducts"),
    ("wrong failure", TEAM, "for I := 0 to Count - 1 do\n    with Slots[I].Part do\n    begin\n      Slots[I].Part.Context := nil;",
     "for I := Count - 1 downto 0 do\n    with Slots[I].Part do\n    begin\n      Slots[I].Part.Context := nil;",
     "TestMultipleFailures"),
    ("cancelled publication", UNIT, "tpPublishing, tpRunning) = tpCancelled",
     "tpPublishing, tpRunning) = tpIdle", "TestCancellationAndBusy"),
    ("stale busy flag", UNIT, "InterlockedExchange(FPhase, tpIdle);",
     "InterlockedExchange(FPhase, tpPublishing);", "TestRepeatedProducts"),
]


def check(args, label, filename=None, before=None, after=None, test=None, startup=False):
    with tempfile.TemporaryDirectory(dir=args.work_dir) as name:
        folder = Path(name).resolve()
        for src in (UNIT, TEAM, "AlgebraLib.DenseSSE2.inc", "AlgebraLib.DenseAVX2.inc"):
            shutil.copyfile(ROOT / "src" / src, folder / src)
        if filename:
            target = folder / filename
            text = target.read_text(encoding="utf-8")
            if text.count(before) != 1:
                raise ValueError(f"Check mutation site for {label}")
            target.write_text(text.replace(before, after), encoding="utf-8")
        (folder / "TeamCheck.lpr").write_text(STARTUP if startup else RUNNER)
        flags = ["-gh", "-gl"] if startup else []
        result = subprocess.run(
            [args.compiler, "-B", "-O2", "-FcUTF8", *flags, "-Fu.", "-FU.", "-FE.",
             f"-Fu{ROOT / 'src'}", f"-Fu{ROOT / 'tests'}", "TeamCheck.lpr"],
            cwd=folder, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=180)
        if result.returncode:
            raise RuntimeError(result.stdout[-1800:])
        exe = folder / ("TeamCheck.exe" if os.name == "nt" else "TeamCheck")
        heap = folder / "heap.log"
        result = subprocess.run(
            [exe, "-a", "--format=plain"], cwd=folder, text=True, timeout=120,
            env={**os.environ, "HEAPTRC": f"log={heap}"},
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        output = result.stdout
        if startup:
            if result.returncode or "partial startup: clean" not in output or not re.search(
                    r"(?m)^0 unfreed memory blocks\s*:\s*0\s*$", heap.read_text(errors="replace")):
                raise RuntimeError(output)
        elif test:
            if result.returncode == 0 or not re.search(
                    rf"(?m)^\s*[\d.,]+\s+{test}\s+(?:Failed|Error):", output):
                raise RuntimeError(f"{label} was not detected by {test}\n{output}")
        elif result.returncode or "N:6 E:0 F:0 I:0" not in output:
            raise RuntimeError(output)
        print(label, "detected" if test else "passed", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--work-dir", type=Path, default=ROOT / "build-temp/team-faults")
    args = parser.parse_args()
    args.work_dir.mkdir(parents=True, exist_ok=True)
    check(args, "control")
    check(args, "partial startup", TEAM, "Part.ThreadId := BeginThread",
          "if I < 3 then Part.ThreadId := BeginThread", startup=True)
    for fault in FAULTS:
        check(args, *fault)
    print("Team mutations detected: 5/5")
