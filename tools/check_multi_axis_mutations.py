"""Check isolated multi-axis reduction faults."""

import argparse
from pathlib import Path

from run_numerical_mutation import ROOT
from targeted_mutations import check_mutations

FAULTS = (
    ("block-stride", "G.BlockStep := G.Outer[0].Stride;", "G.BlockStep := 1;", "TestChannels"),
    ("retained-order", "Result.FShape[J] := FShape[I];",
     "Result.FShape[High(Result.FShape) - J] := FShape[I];", "TestRetainedOrder"),
    ("outer-index", "Index mod Steps[I].Extent", "0", "TestIrregularBlocks"),
    ("duplicate", "if Selected[Axis] then raise ENDArrayError.Create('Duplicate reduction axis.');",
     "if Selected[Axis] then Exit(Self);",
     "TestInvalid", "Accepted invalid axes"),
    ("empty-mean", "if (Op <> rdSum) and (N = 0)", "if False",
     "TestEmpty", "Accepted empty mean"),
    ("trial-average", "N := Length(FValues) div Count;",
     "if (Op = rdPopulationVariance) and not KeepDims then Exit(PopulationVariance(2).Mean(0)); "
     "N := Length(FValues) div Count;", "TestDivisors"),
    ("sample-divisor", "/ (N - Ord(Sample))", "/ N", "TestDivisors"),
    ("compensation", "Result := Total + Correction;", "Result := Total;", "TestCompensation"),
    ("blocks", "G.Blocks := N div G.Width;", "G.Blocks := 1;", "TestChannels"),
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--work-dir", type=Path, default=ROOT / "build-temp/multi-axis-mutations")
    args = parser.parse_args()
    check_mutations(args.compiler, args.work_dir, "src/AlgebraLib.NDArrays.pas",
                    "TestMultiAxis", FAULTS)
    print(f"Multi-axis mutations detected: {len(FAULTS)}")


if __name__ == "__main__":
    main()
