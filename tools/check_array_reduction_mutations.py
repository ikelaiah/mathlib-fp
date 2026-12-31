"""Check isolated axis reduction and numerical faults."""

import argparse
from pathlib import Path

from run_numerical_mutation import ROOT
from targeted_mutations import check_mutations

FAULTS = (
    ("keep-dims", "if KeepDims then Result.Shape[Axis] := 1",
     "if False then Result.Shape[Axis] := 1", "TestCenterTrials"),
    ("stride", "AddTerm(Values[Base + K * Step] * Scale",
     "AddTerm(Values[Base + K] * Scale", "TestAxisOrder"),
    ("last-min", "(X < Best)", "(X <= Best)", "TestFirstIndices"),
    ("last-max", "(X > Best)", "(X >= Best)", "TestFirstIndices"),
    ("index-export", "Result := Copy(FIndices);", "Result := FIndices;",
     "TestIndexOwnership"),
    ("compensation", "Result := Total + Correction;", "Result := Total;",
     "TestCompensation"),
    ("center", " - Residual * (Residual / N)", "", "TestRoundedCenter"),
    ("denominator", "/ (N - Ord(Sample))", "/ N", "TestPopulationAndSample"),
    ("deviation", "then X := Sqrt(X)", "then X := X", "TestPopulationAndSample"),
    ("tiny", "Scale := IntPower(2, 700)", "Scale := 1", "TestRange"),
    ("empty-mean", "rdSum: Required := 0;", "rdSum, rdMean: Required := 0;",
     "TestEmptyLines", "Accepted an empty line"),
    ("finite-extrema", "CheckFinite(X);\n    if (FindMax",
     "if IsNan(X) then CheckFinite(X);\n    if (FindMax",
     "TestNonfinite", "Expected a nonfinite input error"),
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--work-dir", type=Path, default=ROOT / "build-temp/array-reduction-mutations")
    args = parser.parse_args()
    check_mutations(args.compiler, args.work_dir, "src/AlgebraLib.NDArrays.pas",
                    "TestArrayReductions", FAULTS)
    print(f"Array reduction mutations detected: {len(FAULTS)}")


if __name__ == "__main__":
    main()
