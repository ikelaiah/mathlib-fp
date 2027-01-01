"""Compare the public gamma and chi-square tails with mpmath 1.3.0."""

import argparse
import math
import os
from pathlib import Path
import subprocess
import sys
import tempfile

import mpmath as mp


ROOT = Path(__file__).resolve().parents[1]
DRIVER = """program GammaTailProbe;
{$mode objfpc}{$H+}
uses ProbabilityLib.Distributions;
var
  Shape, X: Double;
  DF: Integer;
begin
  while not EOF do
  begin
    ReadLn(Shape, X, DF);
    WriteLn(TProbabilityKit.GammaSurvival(X, Shape, 1));
    if DF > 0 then
      WriteLn(TProbabilityKit.ChiSquaredSurvival(2 * X, DF));
  end;
end.
"""


def cases():
    for a in (1e-250, 1e-24, 1e-10, 0.0001, 0.01, 0.1, 0.124999, 0.125,
              0.25, 0.5, 1.0, 1.2, 2.5, 3.0, 5.0, 10.0, 20.0, 25.5, 50.0,
              100.0, 500.0):
        for x in (1e-200, 1e-40, 1e-10, 0.00001, 0.01, 0.2, 0.5, 0.9,
                  0.99999999999, 1.0, 1.00000000001, 1.12, 2.0, 10.0,
                  40.0, 50.0, 100.0, 300.0, 700.0, 740.0, 750.0, 1000.0,
                  a, a * 1.1, a + 1 - 1e-7, a + 1, a + 1 + 1e-7):
            yield a, x, int(2 * a) if (2 * a).is_integer() else 0


def verify(lines, references):
    maximum = 0.0
    tiny = 0
    if len(lines) != len(references):
        raise ValueError(f"expected {len(references)} results, got {len(lines)}")
    for line, (label, expected) in zip(lines, references):
        actual = float(line)
        valid = 0 <= actual <= 1 and (actual > 0) == (expected > 0)
        if expected >= sys.float_info.min:
            error = abs(actual / expected - 1)
            maximum = max(maximum, error)
            valid = valid and error <= 2e-12
        else:
            tiny += 1
            valid = valid and abs(actual - expected) <= math.ulp(0.0)
        if not valid:
            raise ValueError(f"{label}: got {actual}, expected {expected}")
    return f"{len(lines)} checks, {tiny} subnormal or zero, max relative error {maximum:.3g}"


def run_probe(driver, inputs, references, check):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        probe = work / "GammaTailProbe.pas"
        probe.write_text(driver, encoding="ascii")
        exe = probe.with_suffix(".exe" if os.name == "nt" else "")
        for flags in (["-Cr", "-Co", "-Ci", "-Sa", "-gl"], ["-O3"]):
            subprocess.run([args.compiler, "-B", "-FcUTF8", *flags,
                            f"-Fu{ROOT / 'src'}", f"-FU{work}", f"-FE{work}",
                            str(probe)], check=True, cwd=work)
            lines = subprocess.check_output(
                [str(exe)], text=True, input="".join(inputs), cwd=work
            ).splitlines()
            print(" ".join(flags), check(lines, references))


def main():
    inputs, references = [], []
    with mp.workdps(80):
        for a, x, df in cases():
            upper = float(mp.gammainc(a, x, mp.inf, regularized=True))
            inputs.append(f"{a} {x} {df}\n")
            references.append((f"gamma({x}, {a}, 1)", upper))
            if df:
                references.append((f"chi-square({2*x}, {df})", upper))

    run_probe(DRIVER, inputs, references, verify)


if __name__ == "__main__":
    main()
