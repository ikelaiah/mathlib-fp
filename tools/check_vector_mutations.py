"""Check isolated real-vector validation, storage and numerical faults."""

import argparse
from pathlib import Path

from run_numerical_mutation import ROOT
from targeted_mutations import check_mutations

FAULTS = (
    ("skip-y-tail", "RequireFiniteRealVector(Y, 'AxpyInto', First);", "",
     "TestExceptionalPairs", "accepted invalid Y suffix"),
    ("scalar-priority", "RequireFiniteRealVector(X, 'AxpyInto', First);", "",
     "TestAxpyTailAndErrorOrder", "scalar must be finite"),
    ("sine-reduction", "(X - K * P1) - K * P2", "X - K * P1", "TestSinReduction"),
    ("sine-sign", "if Odd(K) then Result := -Result;", "", "TestReferenceGrid"),
    ("positive-zero", "Destination[I] := System.Sqrt(X[I]);",
     "Destination[I] := Abs(System.Sqrt(X[I]));", "TestSignedZeros"),
    ("early-write", "if NonFiniteInput(X[I]) then",
     "if I = 0 then Destination[0] := 42; if NonFiniteInput(X[I]) then",
     "TestNonFiniteAndDomainErrors", "no partial writes"),
    ("silent-log", "raise EVectorError.Create('LnInto: values must be positive.');",
     "Exit;", "TestCalibrationReport", "Expected EVectorError"),
    ("exp-underflow", "X[I] < -746.0", "X[I] < -710.0", "TestExpBoundaries"),
    ("silent-overflow", "raise EVectorError.Create('ExpInto: result exceeds Double range.');",
     "Exit;", "TestExpBoundaries", "Expected EVectorError"),
    ("drop-rounding-check", "GetRoundMode <> rmNearest", "False", "TestFloatingPointEnvironment"),
    ("replace-buffer", "PrepareRealDestination(X, Destination);\n  case Op of",
     "Destination := Copy(Destination);\n  PrepareRealDestination(X, Destination);\n  case Op of",
     "TestStorageAndEmpty"),
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--work-dir", type=Path, default=ROOT / "build-temp/vector-mutations")
    args = parser.parse_args()
    check_mutations(args.compiler, args.work_dir, "src/AlgebraLib.VectorKernels.pas",
                    "TestVectorTransforms", FAULTS)
    print(f"Vector mutations detected: {len(FAULTS)}")


if __name__ == "__main__":
    main()
