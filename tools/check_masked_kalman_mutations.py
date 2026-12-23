"""Check isolated observation selection, timing, ownership and rollback faults."""

import argparse
from pathlib import Path

from run_numerical_mutation import ROOT
from targeted_mutations import check_mutations

CHANGING = "TestChangingMasks"
CASES = (
    ("channel-order", "Result[D]:=I;", "Result[High(Result)-D]:=I;", CHANGING),
    ("observation-row", "Observation[Indices[I],J];", "Observation[I,J];", CHANGING),
    ("noise-correlation", "R[I,J]:=Work.FConfiguration.",
     "if I=J then R[I,J]:=Work.FConfiguration.", CHANGING),
    ("packed-input", "Measurements[I,Result.Steps[I].ObservedIndices[J]];",
     "Measurements[I,J];", CHANGING),
    ("likelihood-width", "M*Ln(2*STATE_SPACE_PI)+LogDet",
     "FConfiguration.Observation.Rows*Ln(2*STATE_SPACE_PI)+LogDet", CHANGING),
    ("missing-likelihood", "Result.StateMean:=Work.StateMean;",
     "Result.StateMean:=Work.StateMean; Result.LogLikelihood:=-1;", "TestCorrectionTiming"),
    ("advance-update", "Result.Values:=CorrectObserved(",
     "Work.PredictInPlace; Result.Values:=CorrectObserved(", "TestCorrectionTiming"),
    ("skip-gap", "Work.PredictInPlace;\n      Result.Steps[I].Values",
     "if Length(Selected)>0 then Work.PredictInPlace;\n      Result.Steps[I].Values",
     "TestEmptyAndSingleChannel"),
    ("discard-prefix", "Result.LogLikelihood:=Result.LogLikelihood+Contribution;",
     "Result.LogLikelihood:=Contribution;", "TestFullDataParity"),
    ("share-mean", "Result.StateMean:=Copy(FStateMean);",
     "Result.StateMean:=FStateMean;", "TestOwnedSnapshots"),
    ("share-covariance", "Result.StateCovariance:=FStateCovariance.Clone;",
     "Result.StateCovariance:=FStateCovariance;", "TestOwnedSnapshots"),
    ("leak-failed-update", "Work.FStateMean:=Copy(FStateMean);\n  try",
     "Work.FStateMean:=FStateMean;\n  try", "TestInvalidUpdate"),
    ("commit-prefix", "Contribution:=Result.Steps[I].Values.LogLikelihood;",
     "Self:=Work; Contribution:=Result.Steps[I].Values.LogLikelihood;", "TestLateSolveFailure"),
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument("--work-dir", type=Path, default=ROOT / "build-temp/kalman221/mutations")
    args = parser.parse_args()
    check_mutations(args.compiler, args.work_dir, "src/TimeSeriesLib.StateSpace.pas",
                    "TestMaskedKalman", CASES)
    print(f"Masked Kalman mutations detected: {len(CASES)}/{len(CASES)}")


if __name__ == "__main__":
    main()
