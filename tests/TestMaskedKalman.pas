unit TestMaskedKalman;

{$mode objfpc}{$H+}{$J-}

interface

uses
  SysUtils, Math, fpcunit, testregistry, MathBase.SharedTypes,
  AlgebraLib.DenseMatrices, TimeSeriesLib.StateSpace;

type
  TTestMaskedKalman = class(TTestCase)
  published
    procedure TestChangingMasks;
    procedure TestFullDataParity;
    procedure TestCorrectionTiming;
    procedure TestOwnedSnapshots;
    procedure TestEmptyAndSingleChannel;
    procedure TestInvalidUpdate;
    procedure TestInvalidBatch;
    procedure TestLateSolveFailure;
    procedure TestLikelihoodOverflow;
  end;

implementation

{$I MaskedKalmanFixtures.inc}

const
  Budget = 1e-11;

function Tracker: TMultivariateKalmanFilter;
var
  Model: TMultivariateKalmanConfiguration;
begin
  Model := TMultivariateKalmanConfiguration.Create(
    TDenseDoubleMatrix.FromValues(2, 2, MKTransition),
    TDenseDoubleMatrix.FromValues(3, 2, MKObservation),
    TDenseDoubleMatrix.FromValues(2, 2, MKProcessNoise),
    TDenseDoubleMatrix.FromValues(3, 3, MKMeasurementNoise));
  Result := TMultivariateKalmanFilter.Create(Model,
    TDoubleArray.Create(MKInitialMean[0], MKInitialMean[1]),
    TDenseDoubleMatrix.FromValues(2, 2, MKInitialCovariance));
end;

procedure SameMatrix(const Expected, Actual: IDenseDoubleMatrix);
var
  I, J: Integer;
begin
  TAssert.AssertTrue((Expected.Rows = Actual.Rows) and (Expected.Cols = Actual.Cols));
  for I := 0 to Expected.Rows-1 do
    for J := 0 to Expected.Cols-1 do
      TAssert.AssertTrue('matrix equality', Expected[I,J] = Actual[I,J]);
end;

procedure SameState(const A, B: TMultivariateKalmanFilter);
var
  Left, Right: TDoubleArray;
  I: Integer;
begin
  Left := A.StateMean;
  Right := B.StateMean;
  TAssert.AssertEquals(Length(Left), Length(Right));
  for I := 0 to High(Left) do TAssert.AssertTrue('state equality', Left[I] = Right[I]);
  SameMatrix(A.StateCovariance, B.StateCovariance);
end;

procedure Near(const Name: string; Expected, Actual: Double);
begin
  TAssert.AssertTrue(Name + ' finite', not (IsNan(Actual) or IsInfinite(Actual)));
  TAssert.AssertEquals(Name, Expected, Actual, Budget * Max(1.0, Abs(Expected)));
end;

procedure CheckStep(const Ref: TMaskedKalmanReference; const Step: TMaskedKalmanStep);
var
  I, J, D: Integer;
  P, S: IDenseDoubleMatrix;
begin
  D := Ref.Count;
  TAssert.AssertEquals(D, Length(Step.ObservedIndices));
  TAssert.AssertEquals(D, Length(Step.Values.Innovation));
  TAssert.AssertEquals(2, Length(Step.Values.StateMean));
  P := Step.Values.StateCovariance;
  S := Step.Values.InnovationCovariance;
  TAssert.AssertTrue((P.Rows = 2) and (P.Cols = 2));
  for I := 0 to 1 do
  begin
    Near('state', Ref.Mean[I], Step.Values.StateMean[I]);
    for J := 0 to 1 do Near('covariance', Ref.Covariance[2*I+J], P[I,J]);
  end;
  TAssert.AssertTrue('symmetric PSD', (Abs(P[0,1]-P[1,0]) <= Budget) and
    (P[0,0] >= -Budget) and (P[1,1] >= -Budget) and
    (P[0,0]*P[1,1] - P[0,1]*P[1,0] >= -Budget));
  if D = 0 then
  begin
    TAssert.AssertTrue(S = nil);
    TAssert.AssertTrue(Step.Values.LogLikelihood = 0);
  end
  else
    TAssert.AssertTrue((S <> nil) and (S.Rows = D) and (S.Cols = D));
  for I := 0 to D-1 do
  begin
    TAssert.AssertEquals(Ref.Indices[I], Step.ObservedIndices[I]);
    Near('innovation', Ref.Innovation[I], Step.Values.Innovation[I]);
    for J := 0 to D-1 do
      Near('innovation covariance', Ref.InnovationCovariance[D*I+J], S[I,J]);
  end;
  Near('likelihood', Ref.LogLikelihood, Step.Values.LogLikelihood);
end;

procedure Exercise(const Refs: array of TMaskedKalmanReference; Complete, Poison: Boolean);
var
  Filter, Stream, Legacy: TMultivariateKalmanFilter;
  Data: IDenseDoubleMatrix;
  Masks: TKalmanObservationMasks;
  Batch: TMaskedKalmanSeriesResult;
  Step: TMaskedKalmanStep;
  Original: TMultivariateKalmanSeriesResult;
  LegacyStep: TMultivariateKalmanStep;
  Y: TDoubleArray;
  Total: Double;
  I, J: Integer;
begin
  { Use a view with padding between rows. }
  Data := TDenseDoubleMatrix.Zeros(Length(Refs), 5).View(0, 1, Length(Refs), 3);
  SetLength(Masks, Length(Refs));
  SetLength(Y, 3);
  for I := 0 to High(Refs) do
  begin
    SetLength(Masks[I], 3);
    for J := 0 to 2 do
    begin
      Masks[I][J] := Refs[I].Mask[J];
      Data[I,J] := Refs[I].Measurement[J];
      if Poison and not Masks[I][J] then
        case J of
          0: Data[I,J] := NaN;
          1: Data[I,J] := Infinity;
          2: Data[I,J] := NegInfinity;
        end;
    end;
  end;
  Filter := Tracker;
  Stream := Tracker;
  Legacy := Tracker;
  Original := Default(TMultivariateKalmanSeriesResult);
  Batch := Filter.ProcessMasked(Data, Masks);
  TAssert.AssertEquals(Length(Refs), Length(Batch.Steps));
  if Complete then
  begin
    Original := Legacy.Process(Data);
    TAssert.AssertTrue(Original.LogLikelihood = Batch.LogLikelihood);
    SameState(Filter, Legacy);
    Legacy := Tracker;
  end;
  Total := 0;
  for I := 0 to High(Refs) do
  begin
    for J := 0 to 2 do Y[J] := Data[I,J];
    Stream.Predict;
    Step := Stream.UpdateMasked(Y, Masks[I]);
    CheckStep(Refs[I], Step);
    CheckStep(Refs[I], Batch.Steps[I]);
    Total := Total + Step.Values.LogLikelihood;
    Near('cumulative', Refs[I].Cumulative, Total);
    if Complete then
    begin
      Legacy.Predict;
      LegacyStep := Legacy.Update(Y);
      SameState(Stream, Legacy);
      TAssert.AssertTrue(LegacyStep.LogLikelihood = Step.Values.LogLikelihood);
      SameMatrix(Original.StateCovariances[I], Batch.Steps[I].Values.StateCovariance);
      SameMatrix(Original.InnovationCovariances[I], Batch.Steps[I].Values.InnovationCovariance);
      for J := 0 to 1 do
        TAssert.AssertTrue(Original.StateMeans[I,J] = Batch.Steps[I].Values.StateMean[J]);
      for J := 0 to 2 do
        TAssert.AssertTrue(Original.Innovations[I,J] = Batch.Steps[I].Values.Innovation[J]);
    end;
  end;
  TAssert.AssertTrue('batch vs streaming likelihood', Batch.LogLikelihood = Total);
  SameState(Filter, Stream);
  TAssert.AssertEquals(6, Filter.StateSize);
end;

procedure TTestMaskedKalman.TestChangingMasks;
begin
  Exercise(MKDropout, False, False);
  Exercise(MKDropout, False, True);
end;

procedure TTestMaskedKalman.TestFullDataParity;
begin
  Exercise(MKComplete, True, False);
end;

procedure TTestMaskedKalman.TestCorrectionTiming;
var
  Filter: TMultivariateKalmanFilter;
  Step: TMaskedKalmanStep;
begin
  Filter := Tracker;
  Step := Filter.UpdateMasked(TDoubleArray.Create(NaN, Infinity, NegInfinity),
    TKalmanObservationMask.Create(False, False, False));
  SameState(Filter, Tracker);
  AssertTrue((Length(Step.ObservedIndices) = 0) and
    (Length(Step.Values.Innovation) = 0) and (Step.Values.InnovationCovariance = nil)
    and (Step.Values.LogLikelihood = 0));
  Step.Values.StateMean[0] := -42;
  Step.Values.StateCovariance[0,0] := -42;
  SameState(Filter, Tracker);
  Step := Filter.UpdateMasked(TDoubleArray.Create(2.125, NaN, 1.625),
    TKalmanObservationMask.Create(True, False, True));
  CheckStep(MKDirect[0], Step);
end;

procedure TTestMaskedKalman.TestOwnedSnapshots;
var
  Filter, Saved, Control, Prior: TMultivariateKalmanFilter;
  Data: IDenseDoubleMatrix;
  Masks: TKalmanObservationMasks;
  Batch: TMaskedKalmanSeriesResult;
  Step: TMaskedKalmanStep;
begin
  Filter := Tracker;
  Saved := Filter;
  Data := TDenseDoubleMatrix.FromValues(2, 3, [2.5, 0.75, 2, 3, NaN, 2.125]);
  Masks := TKalmanObservationMasks.Create(TKalmanObservationMask.Create(True, True, True),
    TKalmanObservationMask.Create(True, False, True));
  Batch := Filter.ProcessMasked(Data, Masks);
  SameState(Tracker, Saved);
  Saved := Filter;
  Data[0,0] := -42;
  Masks[1][0] := False;
  Batch.Steps[0].Values.StateMean[0] := -42;
  Batch.Steps[0].Values.StateCovariance[0,0] := -42;
  Batch.Steps[0].ObservedIndices[0] := 9;
  CheckStep(MKDropout[1], Batch.Steps[1]);
  Control := Tracker;
  Prior := Control;
  Step := Control.UpdateMasked(TDoubleArray.Create(2.125, NaN, 1.625),
    TKalmanObservationMask.Create(True, False, True));
  SameState(Prior, Tracker);
  Batch.Steps[1].Values.StateMean[0] := -42;
  Batch.Steps[1].Values.StateCovariance[0,0] := -42;
  Near('filter mean', MKDropout[1].Mean[0], Filter.StateMean[0]);
  Near('filter covariance', MKDropout[1].Covariance[0], Filter.StateCovariance[0,0]);
  Filter.Predict;
  Near('saved filter', MKDropout[1].Mean[0], Saved.StateMean[0]);
  Step.Values.StateMean[0] := -42;
  Step.Values.StateCovariance[0,0] := -42;
  Near('step mean', MKDirect[0].Mean[0], Control.StateMean[0]);
  Near('step covariance', MKDirect[0].Covariance[0], Control.StateCovariance[0,0]);
end;

function OneState(const H: IDenseDoubleMatrix): TMultivariateKalmanFilter;
var
  R: IDenseDoubleMatrix;
  I: Integer;
begin
  R := TDenseDoubleMatrix.Zeros(H.Rows, H.Rows);
  for I := 0 to H.Rows-1 do R[I,I] := 1;
  Result := TMultivariateKalmanFilter.Create(TMultivariateKalmanConfiguration.Create(
    TDenseDoubleMatrix.FromValues(1, 1, [2]), H, TDenseDoubleMatrix.Zeros(1, 1), R),
    TDoubleArray.Create(1), TDenseDoubleMatrix.FromValues(1, 1, [1]));
end;

procedure TTestMaskedKalman.TestEmptyAndSingleChannel;
var
  F, Reference: TMultivariateKalmanFilter;
  Batch: TMaskedKalmanSeriesResult;
  Data: IDenseDoubleMatrix;
begin
  F := OneState(TDenseDoubleMatrix.FromValues(1, 1, [1]));
  Reference := F;
  Batch := F.ProcessMasked(TDenseDoubleMatrix.Zeros(0, 1), nil);
  AssertTrue((Length(Batch.Steps) = 0) and (Batch.LogLikelihood = 0));
  SameState(F, Reference);
  Data := TDenseDoubleMatrix.FromValues(2, 1, [NaN, Infinity]);
  Batch := F.ProcessMasked(Data, TKalmanObservationMasks.Create(
    TKalmanObservationMask.Create(False), TKalmanObservationMask.Create(False)));
  AssertTrue(Batch.LogLikelihood = 0);
  Reference.Predict;
  AssertTrue(Batch.Steps[0].Values.StateMean[0] = 2);
  SameMatrix(Reference.StateCovariance, Batch.Steps[0].Values.StateCovariance);
  Reference.Predict;
  SameState(Reference, F);
end;

procedure RejectUpdate(var Filter: TMultivariateKalmanFilter;
  const Y: TDoubleArray; const Mask: TKalmanObservationMask);
var
  Before: TMultivariateKalmanFilter;
begin
  Before := Tracker;
  try
    Filter.UpdateMasked(Y, Mask);
    TAssert.Fail('invalid update accepted');
  except
    on E: EStateSpaceError do SameState(Before, Filter);
  end;
end;

procedure TTestMaskedKalman.TestInvalidUpdate;
var
  Filter: TMultivariateKalmanFilter;
  Mask: TKalmanObservationMask;
begin
  Filter := Tracker;
  Mask := TKalmanObservationMask.Create(True, False, True);
  RejectUpdate(Filter, TDoubleArray.Create(1, 2), Mask);
  RejectUpdate(Filter, TDoubleArray.Create(1, 2, 3), nil);
  RejectUpdate(Filter, TDoubleArray.Create(NaN, 0, 3), Mask);
  RejectUpdate(Filter, TDoubleArray.Create(1, 0, NegInfinity), Mask);
  RejectUpdate(Filter, TDoubleArray.Create(1e200, 0, 0), Mask);
end;

procedure RejectBatch(var Filter: TMultivariateKalmanFilter;
  const Data: IDenseDoubleMatrix; const Masks: TKalmanObservationMasks);
var
  Mean: TDoubleArray;
  P: IDenseDoubleMatrix;
  I: Integer;
begin
  Mean := Filter.StateMean;
  P := Filter.StateCovariance;
  try
    Filter.ProcessMasked(Data, Masks);
    TAssert.Fail('invalid batch accepted');
  except
    on E: EStateSpaceError do
    begin
      for I := 0 to High(Mean) do TAssert.AssertTrue(Mean[I] = Filter.StateMean[I]);
      SameMatrix(P, Filter.StateCovariance);
    end;
  end;
end;

procedure TTestMaskedKalman.TestInvalidBatch;
var
  Filter: TMultivariateKalmanFilter;
  Masks: TKalmanObservationMasks;
  Data: IDenseDoubleMatrix;
begin
  Filter := Tracker;
  Data := TDenseDoubleMatrix.FromValues(2, 3, [3, 4, 5, 1, 2, 3]);
  Masks := TKalmanObservationMasks.Create(TKalmanObservationMask.Create(True, False, True),
    TKalmanObservationMask.Create(False, True));
  RejectBatch(Filter, nil, nil);
  RejectBatch(Filter, Data, nil);
  RejectBatch(Filter, Data, Masks);
  Masks[1] := TKalmanObservationMask.Create(False, True, False);
  RejectBatch(Filter, TDenseDoubleMatrix.Zeros(2, 2), Masks);
  Data[1,1] := NaN;
  RejectBatch(Filter, Data, Masks);
  Data[1,1] := Infinity;
  RejectBatch(Filter, Data, Masks);
end;

procedure TTestMaskedKalman.TestLateSolveFailure;
var
  F, Prefix: TMultivariateKalmanFilter;
  First: TKalmanObservationMask;
begin
  { The first correction succeeds. For the second, the scale of the first
    channel puts the second pivot below the Cholesky tolerance. }
  F := OneState(TDenseDoubleMatrix.FromValues(3, 1, [1e10, 1, 0]));
  First := TKalmanObservationMask.Create(False, True, False);
  Prefix := F;
  Prefix.ProcessMasked(TDenseDoubleMatrix.Zeros(1, 3), TKalmanObservationMasks.Create(First));
  AssertTrue(Prefix.StateMean[0] <> F.StateMean[0]);
  RejectBatch(F, TDenseDoubleMatrix.Zeros(2, 3), TKalmanObservationMasks.Create(
    First, TKalmanObservationMask.Create(True, True, False)));
end;

procedure TTestMaskedKalman.TestLikelihoodOverflow;
var
  F, Prefix: TMultivariateKalmanFilter;
  Batch: TMaskedKalmanSeriesResult;
  Present: TKalmanObservationMask;
begin
  { Each scalar contribution fits in Double, their sum does not. }
  F := OneState(TDenseDoubleMatrix.Zeros(1, 1));
  Present := TKalmanObservationMask.Create(True);
  Prefix := F;
  Batch := Prefix.ProcessMasked(TDenseDoubleMatrix.FromValues(2, 1, [1.2e154, 1.2e154]),
    TKalmanObservationMasks.Create(Present, Present));
  Near('finite prefix', -1.44e308, Batch.LogLikelihood);
  RejectBatch(F, TDenseDoubleMatrix.FromValues(3, 1, [1.2e154, 1.2e154, 1.2e154]),
    TKalmanObservationMasks.Create(Present, Present, Present));
end;

initialization
  RegisterTest(TTestMaskedKalman);
end.
