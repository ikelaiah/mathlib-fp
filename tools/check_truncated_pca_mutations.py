"""Build isolated truncated PCA faults and require the targeted assertion to fail."""

import argparse
import re
import tempfile
from pathlib import Path

from run_numerical_mutation import (
    ROOT,
    Mutation,
    executable_path,
    materialize_mutation,
    run_command,
)

SOURCE = "src/MLLib.Analysis.pas"
ANALYTIC = "TestAnalyticSpectrumAndProjection"
BUDGET = "TestIndependentStartAndBudget"
# Fault name, exact site, replacement, FPCUnit method.
CASES = (
    ("centering", "Means[J] := Anchor + Sum / Data.Rows;", "Means[J] := Anchor;", ANALYTIC),
    (
        "rank-cutoff",
        "RankTolerance := Max(1e-12,",
        "RankTolerance := Max(1e-15,",
        "TestRankAndScale",
    ),
    (
        "variance",
        "StdDev := Result.SingularValues[C] / Sqrt(A.Rows - 1);",
        "StdDev := Result.SingularValues[C] / Sqrt(A.Rows);",
        ANALYTIC,
    ),
    (
        "ratio",
        "Sqr(Fit.SingularValues[C]) / Energy;",
        "Sqr(Fit.SingularValues[C]) / (Energy - Remaining);",
        ANALYTIC,
    ),
    ("reconstruction", "Sqrt(Remaining / Energy);", "Remaining / Energy;", ANALYTIC),
    (
        "held-out-centering",
        "(Data[I,J] - Model.Mean[J]) * Model.Components[C,J]",
        "Data[I,J] * Model.Components[C,J]",
        ANALYTIC,
    ),
    ("residual", "PCAResidualLimit = 1e-9;", "PCAResidualLimit = 1.0;", BUDGET),
    ("second-start", "if (Width < Available) and", "if False and", BUDGET),
    (
        "disagreement",
        "1e-7 * Fit.SingularValues[C] then",
        "10 * Fit.SingularValues[C] then",
        BUDGET,
    ),
    (
        "iteration-limit",
        "(MaximumIterations > 32) then",
        "(MaximumIterations > 33) then",
        "TestInvalidFit",
    ),
)

RUNNER = """program PCAMutation;
{$mode objfpc}{$H+}
uses {$ifdef unix}cthreads,{$endif} consoletestrunner, TestTruncatedPCA;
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


def check(compiler, work, fault=None):
    name = fault[0] if fault else "control"
    with tempfile.TemporaryDirectory(dir=work) as tmp:
        tree = Path(tmp)
        if fault:
            _, needle, replacement, method = fault
            if (ROOT / SOURCE).read_text(encoding="utf-8-sig").count(needle) != 1:
                raise ValueError(f"{name}: expected exactly one mutation site")
            mutation = Mutation(name, SOURCE, needle, replacement, 1, method)
            materialize_mutation(ROOT, tree, mutation)
        (tree / "PCAMutation.lpr").write_text(RUNNER, encoding="utf-8")
        flags = ["-Fusrc"] if fault else []
        build = run_command(
            [
                compiler,
                "-B",
                "-O3",
                "-FcUTF8",
                *flags,
                f"-Fu{ROOT / 'src'}",
                f"-Fu{ROOT / 'tests'}",
                "-FU.",
                "-FE.",
                "PCAMutation.lpr",
            ],
            tree,
            work / f"{name}.build.log",
        )
        if build.returncode:
            raise RuntimeError(f"{name}: build failed\n{build.stdout}")

        methods = [fault[3]] if fault else sorted({case[3] for case in CASES})
        for test in methods:
            result = run_command(
                [
                    str(executable_path(tree, "PCAMutation")),
                    f"--suite=TTestTruncatedPCA.{test}",
                    "--format=plain",
                ],
                tree,
                work / f"{name}.{test}.log",
            )
            counts = [
                int(n)
                for n in re.findall(
                    r"Number of (?:run tests|errors|failures):\s*(\d+)", result.stdout
                )
            ]
            if (
                counts != [1, 0, int(bool(fault))]
                or test not in result.stdout
                or bool(result.returncode) != bool(fault)
            ):
                raise RuntimeError(f"{name}: unexpected {test} result\n{result.stdout}")
        print(f"{name}: {'detected by ' + methods[0] if fault else 'passed'}", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--work-dir", type=Path, default=ROOT / "build-temp/pca-mutations")
    args = parser.parse_args()
    work = args.work_dir.resolve()
    work.mkdir(parents=True, exist_ok=True)
    check(args.compiler, work)
    for fault in CASES:
        check(args.compiler, work, fault)
    print(f"Truncated PCA mutations detected: {len(CASES)}/{len(CASES)}")


if __name__ == "__main__":
    main()
