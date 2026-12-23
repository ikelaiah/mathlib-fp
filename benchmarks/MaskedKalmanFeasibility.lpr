program MaskedKalmanFeasibility;

{ Test-only adapter. Rebuild a smaller model for partial observations so
  the current library performs every prediction and numerical correction. }
{$mode objfpc}{$H+}{$J-}

uses
  SysUtils, Math, MathBase.SharedTypes, AlgebraLib.DenseMatrices,
  TimeSeriesLib.StateSpace;

{$I ../tests/MaskedKalmanFixtures.inc}

type
  TMask = array of Boolean;
  TMasks = array of TMask;
  TObservedStep = record
    Channels: array of Integer;
    Values: TMultivariateKalmanStep;
  end;
  TSteps = array of TObservedStep;
  TMetric = (mu, covariance, innovation, innovationCov, likelihood, cumulative);

const
  Budget = 1e-11;
  Labels: array[TMetric] of string = ('mean', 'covariance', 'innovation',
    'innovation covariance', 'row likelihood', 'cumulative likelihood');

var
  Model: TMultivariateKalmanConfiguration;
  Worst: array[TMetric] of Double = (0, 0, 0, 0, 0, 0);
  MaxAbsError: array[TMetric] of Double = (0, 0, 0, 0, 0, 0);

procedure Check(Condition: Boolean; const Message: string);
begin
  if not Condition then raise Exception.Create(Message);
end;

procedure Compare(Kind: TMetric; Actual, Expected: Double);
var
  Error, Scaled: Double;
begin
  Check(not (IsNan(Actual) or IsInfinite(Actual)), Labels[Kind] + ' nonfinite');
  Error := Abs(Actual - Expected);
  Scaled := Error / Max(1.0, Abs(Expected));
  Worst[Kind] := Max(Worst[Kind], Scaled);
  MaxAbsError[Kind] := Max(MaxAbsError[Kind], Error);
  if Scaled > Budget then
    raise Exception.CreateFmt('%s: %.17g vs %.17g', [Labels[Kind], Actual, Expected]);
end;

function NewFilter: TMultivariateKalmanFilter;
begin
  Result := TMultivariateKalmanFilter.Create(Model,
    TDoubleArray.Create(MKInitialMean[0], MKInitialMean[1]),
    TDenseDoubleMatrix.FromValues(2, 2, MKInitialCovariance));
end;

function Correct(var Filter: TMultivariateKalmanFilter;
  const Y: TDoubleArray; const Mask: TMask): TObservedStep;
var
  I, J, D, M: Integer;
  H, R: IDenseDoubleMatrix;
  Z: TDoubleArray;
  Reduced: TMultivariateKalmanFilter;
begin
  Result := Default(TObservedStep);
  M := Model.Observation.Rows;
  if (Length(Y) <> M) or (Length(Mask) <> M) then
    raise EStateSpaceError.Create('Invalid observation or mask width');
  SetLength(Result.Channels, M);
  D := 0;
  for I := 0 to M-1 do
    if Mask[I] then
    begin
      Result.Channels[D] := I;
      Inc(D);
    end;
  SetLength(Result.Channels, D);
  if D = 0 then
  begin
    Result.Values.StateMean := Filter.StateMean;
    Result.Values.StateCovariance := Filter.StateCovariance;
    Exit;
  end;
  if D = M then
  begin
    Result.Values := Filter.Update(Y);
    Exit;
  end;
  SetLength(Z, D);
  H := TDenseDoubleMatrix.Zeros(D, Model.Observation.Cols);
  R := TDenseDoubleMatrix.Zeros(D, D);
  for I := 0 to D-1 do
  begin
    Z[I] := Y[Result.Channels[I]];
    for J := 0 to H.Cols-1 do
      H[I,J] := Model.Observation[Result.Channels[I],J];
    for J := 0 to D-1 do
      R[I,J] := Model.MeasurementCovariance[Result.Channels[I],Result.Channels[J]];
  end;
  Reduced := TMultivariateKalmanFilter.Create(
    TMultivariateKalmanConfiguration.Create(Model.Transition, H, Model.ProcessCovariance, R),
    Filter.StateMean, Filter.StateCovariance);
  Result.Values := Reduced.Update(Z);
  Filter.Reset(Result.Values.StateMean, Result.Values.StateCovariance);
end;

function ProcessMasked(var Filter: TMultivariateKalmanFilter;
  const Data: IDenseDoubleMatrix; const Masks: TMasks; out Total: Double): TSteps;
var
  Work: TMultivariateKalmanFilter;
  Y: TDoubleArray;
  I, J: Integer;
begin
  Result := nil;
  if (Data = nil) or (Data.Cols <> Model.Observation.Rows) or
    (Length(Masks) <> Data.Rows) then
    raise EStateSpaceError.Create('Invalid series dimensions');
  Work := Filter;
  Total := 0;
  SetLength(Result, Data.Rows);
  SetLength(Y, Data.Cols);
  for I := 0 to Data.Rows-1 do
  begin
    Work.Predict;
    for J := 0 to Data.Cols-1 do Y[J] := Data[I,J];
    Result[I] := Correct(Work, Y, Masks[I]);
    Total := Total + Result[I].Values.LogLikelihood;
    if IsNan(Total) or IsInfinite(Total) then
      raise EStateSpaceError.Create('Invalid cumulative likelihood');
  end;
  Filter := Work;
end;

procedure SameState(const Mean: TDoubleArray; const P: IDenseDoubleMatrix;
  const Expected: TMultivariateKalmanFilter);
var
  I, J: Integer;
  X: TDoubleArray;
  C: IDenseDoubleMatrix;
begin
  X := Expected.StateMean;
  C := Expected.StateCovariance;
  for I := 0 to 1 do
  begin
    Check(Mean[I] = X[I], 'state mean mismatch');
    for J := 0 to 1 do Check(P[I,J] = C[I,J], 'state covariance mismatch');
  end;
end;

procedure Verify(const Step: TObservedStep; const Ref: TMaskedKalmanReference;
  Total: Double);
var
  I, J, D: Integer;
  P, S: IDenseDoubleMatrix;
begin
  D := Ref.Count;
  P := Step.Values.StateCovariance;
  S := Step.Values.InnovationCovariance;
  Check((Length(Step.Channels) = D) and (Length(Step.Values.Innovation) = D),
    'wrong observed dimension');
  Check((Length(Step.Values.StateMean) = 2) and (P.Rows = 2) and (P.Cols = 2),
    'wrong state dimension');
  for I := 0 to 1 do
  begin
    Compare(mu, Step.Values.StateMean[I], Ref.Mean[I]);
    for J := 0 to 1 do Compare(covariance, P[I,J], Ref.Covariance[2*I+J]);
  end;
  Check((Abs(P[0,1]-P[1,0]) <= Budget) and (P[0,0] >= -Budget) and
    (P[1,1] >= -Budget) and (P[0,0]*P[1,1]-P[0,1]*P[1,0] >= -Budget),
    'posterior covariance symmetry or principal minors');
  if D = 0 then
    Check((S = nil) and (Step.Values.LogLikelihood = 0), 'missing diagnostics')
  else
    Check((S <> nil) and (S.Rows = D) and (S.Cols = D), 'innovation shape');
  for I := 0 to D-1 do
  begin
    Check(Step.Channels[I] = Ref.Indices[I], 'wrong sensor order');
    Compare(innovation, Step.Values.Innovation[I], Ref.Innovation[I]);
    for J := 0 to D-1 do
      Compare(innovationCov, S[I,J], Ref.InnovationCovariance[D*I+J]);
  end;
  Compare(likelihood, Step.Values.LogLikelihood, Ref.LogLikelihood);
  Compare(cumulative, Total, Ref.Cumulative);
end;

procedure CheckSeries(const Refs: array of TMaskedKalmanReference;
  Complete, Poison: Boolean);
var
  I, J, K: Integer;
  Batch, Stream, Legacy, Predicted: TMultivariateKalmanFilter;
  Data: IDenseDoubleMatrix;
  Y: TDoubleArray;
  Masks: TMasks;
  Steps: TSteps;
  Current: TObservedStep;
  Original: TMultivariateKalmanSeriesResult;
  Total, Running, BatchRunning: Double;
begin
  Data := TDenseDoubleMatrix.Zeros(Length(Refs), 3);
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
  Original := Default(TMultivariateKalmanSeriesResult);
  Batch := NewFilter;
  Stream := NewFilter;
  Steps := ProcessMasked(Batch, Data, Masks, Total);
  Check(Length(Steps) = Length(Refs), 'batch length');
  if Complete then
  begin
    Legacy := NewFilter;
    Original := Legacy.Process(Data);
    Check(Original.LogLikelihood = Total, 'full batch likelihood parity');
    SameState(Batch.StateMean, Batch.StateCovariance, Legacy);
  end;
  Running := 0;
  BatchRunning := 0;
  for I := 0 to High(Refs) do
  begin
    Stream.Predict;
    Predicted := Stream;
    for J := 0 to 2 do Y[J] := Data[I,J];
    Current := Correct(Stream, Y, Masks[I]);
    Running := Running + Current.Values.LogLikelihood;
    Verify(Current, Refs[I], Running);
    BatchRunning := BatchRunning + Steps[I].Values.LogLikelihood;
    Verify(Steps[I], Refs[I], BatchRunning);
    SameState(Steps[I].Values.StateMean, Steps[I].Values.StateCovariance, Stream);
    if Refs[I].Count = 0 then
      SameState(Stream.StateMean, Stream.StateCovariance, Predicted);
    if Complete then
    begin
      for J := 0 to 1 do
      begin
        Check(Original.StateMeans[I,J] = Current.Values.StateMean[J], 'full mean parity');
        for K := 0 to 1 do
          Check(Original.StateCovariances[I][J,K] = Current.Values.StateCovariance[J,K],
            'full covariance parity');
      end;
      for J := 0 to 2 do
      begin
        Check(Original.Innovations[I,J] = Current.Values.Innovation[J], 'full innovation parity');
        for K := 0 to 2 do
          Check(Original.InnovationCovariances[I][J,K] = Current.Values.InnovationCovariance[J,K],
            'full innovation covariance parity');
      end;
    end;
    if (not Complete) and (I = High(Refs)) then
    begin
      Check((Refs[I-1].Count = 0) and (Refs[I].Count = 3) and
        (Current.Values.StateCovariance[0,0] < Predicted.StateCovariance[0,0]) and
        (Abs(Current.Values.StateMean[0]-Y[0]) < Abs(Predicted.StateMean[0]-Y[0])),
        'sensor recovery');
      if not Poison then
        WriteLn('Recovery position variance: ', Predicted.StateCovariance[0,0]:0:8,
          ' -> ', Current.Values.StateCovariance[0,0]:0:8);
    end;
  end;
  Check(Total = Running, 'batch vs streaming likelihood');
  SameState(Batch.StateMean, Batch.StateCovariance, Stream);
end;

procedure CheckDirect;
var
  Filter: TMultivariateKalmanFilter;
  Corrected: TObservedStep;
  Diagonal: TMultivariateKalmanStep;
  Difference: Double;
  Y: TDoubleArray;
  Mask: TMask;
  I: Integer;
begin
  SetLength(Y, 3);
  SetLength(Mask, 3);
  for I := 0 to 2 do
  begin
    Y[I] := MKDirect[0].Measurement[I];
    Mask[I] := MKDirect[0].Mask[I];
  end;
  Filter := NewFilter;
  Corrected := Correct(Filter, Y, Mask);
  Verify(Corrected, MKDirect[0], Corrected.Values.LogLikelihood);
  SameState(Corrected.Values.StateMean, Corrected.Values.StateCovariance, Filter);
  { Negative control. Removing only the retained correlation must change the mean. }
  Filter := TMultivariateKalmanFilter.Create(
    TMultivariateKalmanConfiguration.Create(Model.Transition,
      TDenseDoubleMatrix.FromValues(2, 2, [1, 0, 1, -0.5]),
      Model.ProcessCovariance, TDenseDoubleMatrix.FromValues(2, 2, [0.5, 0, 0, 0.375])),
    TDoubleArray.Create(MKInitialMean[0], MKInitialMean[1]),
    TDenseDoubleMatrix.FromValues(2, 2, MKInitialCovariance));
  Diagonal := Filter.Update(TDoubleArray.Create(Y[0], Y[2]));
  Difference := Abs(Diagonal.StateMean[0]-Corrected.Values.StateMean[0]);
  Check(Difference > 1e-4, 'correlation control is insensitive');
  WriteLn('Position change ignoring correlation: ', Difference:0:8);
end;

procedure ExpectRejected(const Data: IDenseDoubleMatrix; const Masks: TMasks);
var
  Filter, Before: TMultivariateKalmanFilter;
  Total: Double;
begin
  Before := NewFilter;
  Filter := NewFilter;
  try
    ProcessMasked(Filter, Data, Masks, Total);
  except
    on E: EStateSpaceError do
    begin
      SameState(Filter.StateMean, Filter.StateCovariance, Before);
      Exit;
    end;
  end;
  raise Exception.Create('invalid batch accepted');
end;

procedure CheckErrors;
var
  Filter: TMultivariateKalmanFilter;
  Data, Bad: IDenseDoubleMatrix;
  Masks: TMasks;
  Steps: TSteps;
  Total: Double;
begin
  Filter := NewFilter;
  Masks := nil;
  Steps := ProcessMasked(Filter, TDenseDoubleMatrix.Zeros(0, 3), Masks, Total);
  Check((Length(Steps) = 0) and (Total = 0), 'empty series');
  SameState(Filter.StateMean, Filter.StateCovariance, NewFilter);
  Data := TDenseDoubleMatrix.FromValues(2, 3, [2, 0.5, 1.75, 3, 1, 2]);
  ExpectRejected(Data, Masks);
  SetLength(Masks, 2);
  Masks[0] := TMask.Create(True, False, True);
  Masks[1] := TMask.Create(False, True);
  ExpectRejected(Data, Masks);
  Masks[1] := TMask.Create(False, True, True);
  ExpectRejected(TDenseDoubleMatrix.Zeros(2, 2), Masks);
  Data[1,1] := NaN;
  ExpectRejected(Data, Masks);
  Data[1,1] := Infinity;
  ExpectRejected(Data, Masks);
  Bad := Model.MeasurementCovariance.Clone;
  Bad[0,0] := -1;
  try
    TMultivariateKalmanConfiguration.Create(Model.Transition, Model.Observation,
      Model.ProcessCovariance, Bad);
  except
    on E: EStateSpaceError do Exit;
  end;
  raise Exception.Create('indefinite measurement covariance accepted');
end;

var
  Kind: TMetric;
begin
  Model := TMultivariateKalmanConfiguration.Create(
    TDenseDoubleMatrix.FromValues(2, 2, MKTransition),
    TDenseDoubleMatrix.FromValues(3, 2, MKObservation),
    TDenseDoubleMatrix.FromValues(2, 2, MKProcessNoise),
    TDenseDoubleMatrix.FromValues(3, 3, MKMeasurementNoise));
  CheckSeries(MKDropout, False, False);
  CheckSeries(MKDropout, False, True);
  CheckSeries(MKComplete, True, False);
  CheckDirect;
  CheckErrors;
  for Kind := Low(TMetric) to High(TMetric) do
    WriteLn(Labels[Kind], ' max abs=', MaxAbsError[Kind], ' scaled=', Worst[Kind]);
  WriteLn('Masked Kalman feasibility: PASS');
end.
