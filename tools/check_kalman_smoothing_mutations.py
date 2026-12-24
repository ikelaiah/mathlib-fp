"""Verify that each isolated smoother fault causes one FPCUnit assertion failure."""

import argparse
from pathlib import Path

from run_numerical_mutation import ROOT
from targeted_mutations import check_mutations

DROP = "TestDropout"
CASES = (
    (
        "skip-sweep",
        "if Length(Predictions)=0 then Exit;",
        "if Length(Predictions)>=0 then Exit;",
        DROP,
    ),
    ("first-state", "High(Predictions) downto 0", "High(Predictions) downto 1", DROP),
    (
        "transpose-transition",
        "MatrixMultiply(Transition,Filtered)",
        "MatrixMultiply(MatrixTranspose(Transition),Filtered)",
        DROP,
    ),
    (
        "wrong-solve",
        "FactorCholesky(Predictions[I].Covariance)",
        "FactorCholesky(Filtered)",
        DROP,
    ),
    (
        "reverse-residual",
        "History.StateMeans[I+1,J]-Predictions[I].Mean[J]",
        "Predictions[I].Mean[J]-History.StateMeans[I+1,J]",
        "TestRandomWalk",
    ),
    ("current-mean", "History.StateMeans[I+1,J]", "History.StateMeans[I,J]", DROP),
    (
        "shared-prediction",
        "Predictions[I-1].Mean:=Copy(Work.FStateMean);",
        "Predictions[I-1].Mean:=Work.FStateMean;",
        DROP,
    ),
    (
        "omit-covariance",
        "History.StateCovariances[I]:=P;",
        "History.StateCovariances[I]:=Filtered;",
        DROP,
    ),
    (
        "gain-transpose",
        "MatrixMultiply(Gain,Delta),MatrixTranspose(Gain)",
        "MatrixMultiply(Gain,Delta),Gain",
        DROP,
    ),
    (
        "wrong-mask",
        "        Indices:=ObservedChannels(Masks[I],Measurements.Cols);",
        "Indices:=ObservedChannels(Masks[0],Measurements.Cols);",
        "TestRandomWalk",
    ),
    (
        "complete-channel",
        "Selected[J]:=Measurements[I,J];",
        "Selected[J]:=Measurements[I,0];",
        "TestComplete",
    ),
    (
        "terminal-mean",
        "History.StateMeans[I,J]:=Step.StateMean[J];",
        "History.StateMeans[I,J]:=Step.StateMean[J]+Ord(I=Count-1);",
        "TestIntervalEdges",
    ),
    (
        "alias-rows",
        "History.StateCovariances[I]:=P;",
        "History.StateCovariances[I]:=History.StateCovariances[I+1];",
        "TestOwnership",
    ),
    (
        "ignore-singular",
        "raise EStateSpaceError.CreateFmt('Smooth: backward solve at row %d: %s',\n          [I,E.Message]);",
        "Exit;",
        "TestSingularPrediction",
    ),
    (
        "failed-query-advance",
        "Result:=SmoothInterval(Self,Measurements,Masks,True);",
        "try Result:=SmoothInterval(Self,Measurements,Masks,True); except Predict; raise; end;",
        "TestInvalidInterval",
    ),
    (
        "history-undercount",
        "Result:=(2*StepCount-1)*PairBytes;",
        "Result:=StepCount*PairBytes;",
        "TestHistoryBytes",
    ),
    (
        "history-bound",
        "if StepCount>(High(SizeInt) div PairBytes+1) div 2 then",
        "if StepCount>(High(SizeInt) div PairBytes+1) div 2+1 then",
        "TestHistoryBytes",
    ),
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compiler", default="fpc")
    parser.add_argument(
        "--work-dir", type=Path, default=ROOT / "build-temp/smoothing222/mutations"
    )
    args = parser.parse_args()
    check_mutations(
        args.compiler,
        args.work_dir,
        "src/TimeSeriesLib.StateSpace.pas",
        "TestKalmanSmoothing",
        CASES,
    )
    print(f"Kalman smoothing mutations detected: {len(CASES)}/{len(CASES)}")


if __name__ == "__main__":
    main()
