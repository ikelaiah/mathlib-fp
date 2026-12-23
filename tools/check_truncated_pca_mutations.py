"""Build isolated truncated PCA faults and require the targeted assertion to fail."""

import argparse
from pathlib import Path

from run_numerical_mutation import ROOT
from targeted_mutations import check_mutations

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
        "RootDegreesOfFreedom := Sqrt(Double(A.Rows - 1));",
        "RootDegreesOfFreedom := Sqrt(Double(A.Rows));",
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


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--work-dir", type=Path, default=ROOT / "build-temp/pca-mutations")
    args = parser.parse_args()
    check_mutations(args.compiler, args.work_dir, SOURCE, "TestTruncatedPCA", CASES)
    print(f"Truncated PCA mutations detected: {len(CASES)}/{len(CASES)}")


if __name__ == "__main__":
    main()
