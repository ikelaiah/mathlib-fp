"""Check isolated indexing, ownership and broadcasting faults."""

import argparse
from pathlib import Path

from run_numerical_mutation import ROOT
from targeted_mutations import check_mutations

FAULTS = (
    ("exports", "Result := Copy(FValues);", "Result := FValues;",
     "TestOwnershipAndOrder"),
    ("coordinates", "Result := Result * Dimensions[I] + Indices[I];",
     "Result := Result + Indices[I];", "TestReshape"),
    ("step", "I * Extent + Start + J * Step", "I * Extent + Start + J",
     "TestSlice"),
    ("right-alignment", "OutputRank - Length(Dimensions) + Axis",
     "Axis", "TestChannelAndTrial"),
    ("subtract", "FValues[Left] - Other.FValues[Right]",
     "Other.FValues[Right] - FValues[Left]", "TestTwoSided"),
    ("product", "FValues[Left] * Other.FValues[Right]",
     "FValues[Left] + Other.FValues[Right]", "TestScalars"),
    ("empty-axis", "if LeftExtent = 1 then", "if (LeftExtent = 1) and (Length(FValues) > 0) then",
     "TestEmptyAxes"),
    ("mismatch", "if (LeftExtent <> RightExtent) and",
     "if (LeftExtent > RightExtent) and", "TestIncompatibleShapes"),
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--work-dir", type=Path, default=ROOT / "build-temp/ndarray-mutations")
    args = parser.parse_args()
    check_mutations(args.compiler, args.work_dir, "src/AlgebraLib.NDArrays.pas",
                    "TestNDArrays", FAULTS)
    print(f"Array mutations detected: {len(FAULTS)}")


if __name__ == "__main__":
    main()
