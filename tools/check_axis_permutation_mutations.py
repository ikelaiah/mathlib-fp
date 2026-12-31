"""Check isolated axis permutation faults."""

import argparse
from pathlib import Path

from run_numerical_mutation import ROOT
from targeted_mutations import check_mutations

FAULTS = (
    ("direction", "Axis := Order[I];", "Axis := Order[Order[I]];", "TestCycle"),
    ("stride", "Steps[Position[I] - 1] := BlockSize;",
     "Steps[Position[I] - 1] := 0;", "TestCycle"),
    ("duplicate", "if Position[Axis] <> 0 then", "if False then",
     "TestInvalid", "Accepted invalid permutation"),
    ("empty", "if Length(FValues) = 0 then Exit(Output);",
     "if Length(FValues) = 0 then Exit(Self);", "TestEmpty"),
    ("singleton", "Output.FValues := FValues;", "Exit(Self);",
     "TestScalarAndSingletons"),
    ("block", "Output.FValues[Dest], BlockSize * SizeOf(Double)",
     "Output.FValues[Dest], SizeOf(Double)", "TestBlocks"),
    ("rewind", "Dec(Source, (Coordinates[I] - 1) * Steps[I]);",
     "Source := 0;", "TestTrial"),
    ("bits", "Move(FValues[Source], Output.FValues[Dest],",
     "if PUInt64(@FValues[Source])^ <> (QWord(1) shl 63) then Move(FValues[Source], Output.FValues[Dest],",
     "TestBits"),
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--work-dir", type=Path, default=ROOT / "build-temp/axis-permutation-mutations")
    args = parser.parse_args()
    check_mutations(args.compiler, args.work_dir, "src/AlgebraLib.NDArrays.pas",
                    "TestAxisPermutation", FAULTS)
    print(f"Axis permutation mutations detected: {len(FAULTS)}")


if __name__ == "__main__":
    main()
