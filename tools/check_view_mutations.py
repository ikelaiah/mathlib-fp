"""Exercise selection, retained storage, arithmetic and destination faults."""

import argparse
from pathlib import Path

from run_numerical_mutation import ROOT
from targeted_mutations import check_mutations

FAULTS = (
    ("frame", "if Length(Data) mod ChannelCount <> 0 then", "if False then",
     "TestChannels", "accepted invalid channel"),
    ("backward", "Stride < -(First div (Count - 1))", "False",
     "TestSliceBounds", "accepted invalid slice"),
    ("snapshot", "Result.FData := Data;", "Result.FData := Copy(Data);",
     "TestLifetime", "live alias"),
    ("overlap", "if (FData <> nil) and (Pointer(Destination) = Pointer(FData)) then",
     "if False then", "TestOverlap", "alias resized"),
    ("resize", "if Length(Destination) <> Count then SetLength(Destination, Count);",
     "Destination := nil; SetLength(Destination, Count);", "TestReuse", "reuse"),
    ("early-output", "Gain := Factor;", "Gain := Factor; PrepareOutput(Destination);",
     "TestLateFailure", "resized too early"),
    ("missing-factor", "if NonFiniteInput(Factor) then", "if False then",
     "TestLateFailure", "invalid factor"),
    ("compensation", "AddCompensated(FiniteSample(I), Result, Compensation);",
     "Result := Result + FiniteSample(I);", "TestReductionAccuracy", "compensated"),
    ("norm", "Result := Scale * System.Sqrt(Squares);",
     "Result := System.Sqrt(Squares);", "TestSelectedOnly"),
    ("offset", "Position := FFirst + Index * FStride;",
     "Position := FFirst + Index * FStride; if Index = 0 then Position := 0;",
     "TestSelectionGrid"),
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--work-dir", type=Path, default=ROOT / "build-temp/view-mutations")
    args = parser.parse_args()
    check_mutations(args.compiler, args.work_dir, "src/AlgebraLib.VectorKernels.pas",
                    "TestVectorViews", FAULTS)
    print(f"View mutations detected: {len(FAULTS)}")


if __name__ == "__main__":
    main()
