"""Independent log-survival sweep with mpmath 1.3.0, including true underflow."""

import math
import sys

import mpmath as mp

from check_gamma_tails import cases, run_probe

DRIVER = """program LogTailProbe;
{$mode objfpc}{$H+}
uses ProbabilityLib.Distributions;
var
  A, X, Rate: Double;
  DF: Integer;
begin
  while not EOF do
  begin
    ReadLn(A, X, Rate, DF);
    WriteLn(TProbabilityKit.GammaLogSurvival(X, A, Rate), ' ',
            TProbabilityKit.GammaSurvival(X, A, Rate));
    if DF > 0 then
      WriteLn(TProbabilityKit.ChiSquaredLogSurvival(2 * X, DF), ' ',
              TProbabilityKit.ChiSquaredSurvival(2 * X, DF));
  end;
end.
"""


def inputs_and_references():
    inputs, references = [], []
    grid = [(a, x, 1.0, df) for a, x, df in cases()]
    grid.extend((a, z / rate, rate, 0) for a in (0.01, 0.75, 2.5, 15.5)
                for z in (0.125, 1, 8, 800, 1000, 5000) for rate in (0.25, 2.0))
    grid.extend([(1.0, 800.0, 1.0, 2), (1.0, 1000.0, 1.0, 2)])
    with mp.workdps(90):
        for a, x, rate, df in grid:
            inputs.append(f"{a} {x} {rate} {df}\n")
            z = mp.mpf(x) * rate
            # Choose the smaller integral so 1 - tiny never rounds to one.
            p = mp.gammainc(a, 0, z, regularized=True)
            expected = float(mp.log1p(-p) if p < 0.5 else
                             mp.log(mp.gammainc(a, z, mp.inf, regularized=True)))
            references.append((f"gamma({x}, {a}, {rate})", expected))
            if df:
                references.append((f"chi-square({2*x}, {df})", expected))
    return inputs, references


def verify(lines, references):
    if len(lines) != len(references):
        raise ValueError(f"expected {len(references)} rows, got {len(lines)}")
    worst = agreement = underflow = 0
    for line, (label, expected) in zip(lines, references):
        actual, ordinary = map(float, line.split())
        error = abs(actual - expected)
        if not (math.isfinite(actual) and actual <= 0 and error <= 2e-11
                and 0 <= ordinary <= 1):
            raise ValueError(f"{label}: got {actual}, expected {expected}, Q={ordinary}")
        worst = max(worst, error)
        if ordinary >= sys.float_info.min:
            agreement = max(agreement, abs(math.log(ordinary) - actual))
        elif ordinary == 0:
            underflow += 1
    if agreement > 2e-11 or not underflow:
        raise ValueError(f"ordinary disagreement {agreement}, underflow count {underflow}")
    return (f"{len(lines)} checks, {underflow} ordinary zeros, "
            f"max absolute error {worst:.3g}, max normal disagreement {agreement:.3g}")


if __name__ == "__main__":
    run_probe(DRIVER, *inputs_and_references(), verify)
