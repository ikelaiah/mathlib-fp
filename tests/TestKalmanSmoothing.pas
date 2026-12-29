unit TestKalmanSmoothing;

{$mode objfpc}{$H+}{$J-}

interface

uses
  SysUtils, Math, fpcunit, testregistry, MathBase.SharedTypes,
  AlgebraLib.DenseMatrices, TimeSeriesLib.StateSpace;

type
  TTestKalmanSmoothing = class(TTestCase)
  published
    procedure TestDropout;
    procedure TestComplete;
    procedure TestIntervalEdges;
    procedure TestRandomWalk;
    procedure TestOwnership;
    procedure TestHistoryBytes;
    procedure TestInvalidInterval;
    procedure TestSingularPrediction;
    procedure TestPredictionOverflow;
  end;

implementation

{$I KalmanSmoothingFixtures.inc}

const
  Budget = 1e-11;

function Tracker: TMultivariateKalmanFilter;
var
  Model: TMultivariateKalmanConfiguration;
begin
  Model := TMultivariateKalmanConfiguration.Create(
    TDenseDoubleMatrix.FromValues(2, 2, KSTransition),
    TDenseDoubleMatrix.FromValues(3, 2, KSObservation),
    TDenseDoubleMatrix.FromValues(2, 2, KSProcessNoise),
    TDenseDoubleMatrix.FromValues(3, 3, KSMeasurementNoise));
  Result := TMultivariateKalmanFilter.Create(Model,
    TDoubleArray.Create(KSInitialMean[0], KSInitialMean[1]),
    TDenseDoubleMatrix.FromValues(2, 2, KSInitialCovariance));
end;

function Walk(Noise: Double): TMultivariateKalmanFilter;
var
  UnitValue: IDenseDoubleMatrix;
  Model: TMultivariateKalmanConfiguration;
begin
  UnitValue := TDenseDoubleMatrix.FromValues(1, 1, [1]);
  Model := TMultivariateKalmanConfiguration.Create(UnitValue, UnitValue,
    TDenseDoubleMatrix.FromValues(1, 1, [Noise]), UnitValue);
  Result := TMultivariateKalmanFilter.Create(Model, TDoubleArray.Create(0),
    TDenseDoubleMatrix.Zeros(1, 1));
end;

procedure Inputs(const Refs: array of TSmoothingReference;
  out Data: IDenseDoubleMatrix; out Masks: TKalmanObservationMasks);
var
  I, J: Integer;
begin
  Data := TDenseDoubleMatrix.Zeros(Length(Refs), 3);
  SetLength(Masks, Length(Refs));
  for I := 0 to High(Refs) do
  begin
    SetLength(Masks[I], 3);
    for J := 0 to 2 do
    begin
      Masks[I][J] := Refs[I].Mask[J];
      Data[I,J] := Refs[I].Measurement[J];
    end;
  end;
end;

procedure SameState(const A, B: TMultivariateKalmanFilter);
var
  Left, Right: TDoubleArray;
  P, Q: IDenseDoubleMatrix;
  I, J: Integer;
begin
  Left := A.StateMean;
  Right := B.StateMean;
  P := A.StateCovariance;
  Q := B.StateCovariance;
  TAssert.AssertEquals(Length(Left), Length(Right));
  for I := 0 to High(Left) do
  begin
    TAssert.AssertTrue('caller mean', Left[I] = Right[I]);
    for J := 0 to High(Left) do
      TAssert.AssertTrue('caller covariance', P[I,J] = Q[I,J]);
  end;
end;

procedure Near(Expected, Actual: Double);
begin
  TAssert.AssertTrue('finite moment', not (IsNan(Actual) or IsInfinite(Actual)));
  TAssert.AssertEquals(Expected, Actual, Budget * Max(1.0, Abs(Expected)));
end;

procedure CheckPSD(A, B, C, D: Double);
begin
  TAssert.AssertTrue('symmetry', Abs(B-C) <= Budget);
  TAssert.AssertTrue('minimum eigenvalue', (A+D-Hypot(A-D, B+C))/2 >= -Budget);
end;

procedure Exercise(const Refs: array of TSmoothingReference;
  Complete, Absent: Boolean);
var
  Filter, ForwardFilter: TMultivariateKalmanFilter;
  Data, P, Q: IDenseDoubleMatrix;
  Masks: TKalmanObservationMasks;
  Actual, Control: TKalmanSmoothingResult;
  Batch: TMaskedKalmanSeriesResult;
  Plain: TMultivariateKalmanSeriesResult;
  I, J, K: Integer;
begin
  Filter := Tracker;
  ForwardFilter := Tracker;
  Inputs(Refs, Data, Masks);
  Batch := ForwardFilter.ProcessMasked(Data, Masks);
  Actual := Filter.SmoothMasked(Data, Masks);
  if Complete then
  begin
    Control := Filter.Smooth(Data);
    ForwardFilter := Tracker;
    Plain := ForwardFilter.Process(Data);
    I := High(Refs);
    if I >= 0 then
      for J := 0 to 1 do
      begin
        TAssert.AssertTrue('complete terminal mean', Control.StateMeans[I,J] =
          Plain.StateMeans[I,J]);
        for K := 0 to 1 do
          TAssert.AssertTrue('complete terminal covariance',
            Control.StateCovariances[I][J,K] = Plain.StateCovariances[I][J,K]);
      end;
  end
  else
  begin
    for I := 0 to High(Refs) do
      for J := 0 to 2 do
        if not Masks[I][J] then
          case J of
            0: Data[I,J] := NaN;
            1: Data[I,J] := Infinity;
            2: Data[I,J] := NegInfinity;
          end;
    Control := Filter.SmoothMasked(Data, Masks);
  end;
  SameState(Filter, Tracker);
  TAssert.AssertEquals(Length(Refs), Control.StateMeans.Rows);
  TAssert.AssertEquals(2, Control.StateMeans.Cols);
  TAssert.AssertEquals(Length(Refs), Length(Control.StateCovariances));
  TAssert.AssertEquals(Length(Refs), Actual.StateMeans.Rows);
  TAssert.AssertEquals(2, Actual.StateMeans.Cols);
  TAssert.AssertEquals(Length(Refs), Length(Actual.StateCovariances));
  for I := 0 to High(Refs) do
  begin
    P := Actual.StateCovariances[I];
    Q := Batch.Steps[I].Values.StateCovariance;
    TAssert.AssertTrue('state covariance dimensions', (P.Rows = 2) and (P.Cols = 2));
    for J := 0 to 1 do
    begin
      Near(Refs[I].Mean[J], Actual.StateMeans[I,J]);
      TAssert.AssertTrue('mean parity', Actual.StateMeans[I,J] = Control.StateMeans[I,J]);
      if Absent or (I = High(Refs)) then
        TAssert.AssertTrue('filtered mean', Actual.StateMeans[I,J] =
          Batch.Steps[I].Values.StateMean[J]);
      for K := 0 to 1 do
      begin
        Near(Refs[I].Covariance[2*J+K], P[J,K]);
        TAssert.AssertTrue('covariance parity', P[J,K] = Control.StateCovariances[I][J,K]);
        if Absent or (I = High(Refs)) then
          TAssert.AssertTrue('filtered covariance', P[J,K] = Q[J,K]);
      end;
    end;
    CheckPSD(P[0,0], P[0,1], P[1,0], P[1,1]);
    CheckPSD(Q[0,0]-P[0,0], Q[0,1]-P[0,1], Q[1,0]-P[1,0], Q[1,1]-P[1,1]);
  end;
  SameState(Filter, Tracker);
end;

procedure TTestKalmanSmoothing.TestDropout;
begin
  Exercise(KSDropout, False, False);
end;

procedure TTestKalmanSmoothing.TestComplete;
begin
  Exercise(KSComplete, True, False);
end;

procedure TTestKalmanSmoothing.TestIntervalEdges;
begin
  Exercise([], True, False);
  Exercise(KSSingle, False, False);
  Exercise(KSEdges, False, False);
  Exercise(KSAbsent, False, True);
end;

procedure TTestKalmanSmoothing.TestRandomWalk;
var
  Filter: TMultivariateKalmanFilter;
  Data: IDenseDoubleMatrix;
  Masks: TKalmanObservationMasks;
  Actual: TKalmanSmoothingResult;
begin
  Filter := Walk(1);
  Data := TDenseDoubleMatrix.FromValues(2, 1, [NaN, 3]);
  Masks := TKalmanObservationMasks.Create(TKalmanObservationMask.Create(False),
    TKalmanObservationMask.Create(True));
  Actual := Filter.SmoothMasked(Data, Masks);
  Near(1, Actual.StateMeans[0,0]);
  Near(2, Actual.StateMeans[1,0]);
  Near(2/3, Actual.StateCovariances[0][0,0]);
  Near(2/3, Actual.StateCovariances[1][0,0]);
  SameState(Filter, Walk(1));
end;

procedure TTestKalmanSmoothing.TestOwnership;
var
  Filter, Expected: TMultivariateKalmanFilter;
  Data: IDenseDoubleMatrix;
  Masks: TKalmanObservationMasks;
  A, B: TKalmanSmoothingResult;
  I, J: Integer;
begin
  Filter := Tracker;
  Filter.Predict;
  Expected := Tracker;
  Expected.Predict;
  Inputs(KSDropout, Data, Masks);
  A := Filter.SmoothMasked(Data, Masks);
  B := Filter.SmoothMasked(Data, Masks);
  for I := 0 to High(Masks) do
    for J := 0 to 2 do
    begin
      AssertTrue(Data[I,J] = KSDropout[I].Measurement[J]);
      AssertTrue(Masks[I][J] = KSDropout[I].Mask[J]);
    end;
  SameState(Filter, Expected);
  Expected.ProcessMasked(Data, Masks);
  AssertTrue('start at current state', A.StateMeans[High(Masks),0] = Expected.StateMean[0]);
  A.StateMeans[0,0] := -100;
  A.StateCovariances[0][0,0] := -101;
  A.StateCovariances[High(Masks)][0,0] := -102;
  AssertTrue(B.StateMeans[0,0] <> -100);
  AssertTrue(B.StateCovariances[0][0,0] >= 0);
  AssertTrue(B.StateCovariances[High(Masks)][0,0] >= 0);
  AssertTrue(A.StateCovariances[1][0,0] = B.StateCovariances[1][0,0]);
  Expected := Tracker;
  Expected.Predict;
  SameState(Filter, Expected);
  Data[1,0] := -103;
  Filter.Predict;
  AssertTrue(B.StateMeans[1,0] <> -103);
  AssertTrue(A.StateMeans[0,0] = -100);
end;

procedure TTestKalmanSmoothing.TestHistoryBytes;
var
  Filter: TMultivariateKalmanFilter;
  Limit: SizeInt;

  procedure Reject(Count: SizeInt);
  begin
    try
      Filter.SmoothingHistoryBytes(Count);
      Fail('Invalid history length accepted');
    except
      on E: EStateSpaceError do AssertTrue(E.Message <> '');
    end;
  end;

begin
  Filter := Default(TMultivariateKalmanFilter);
  Reject(0);
  Filter := Tracker;
  AssertTrue(Filter.SmoothingHistoryBytes(0) = 0);
  AssertTrue(Filter.SmoothingHistoryBytes(1) = 48);
  AssertTrue(Filter.SmoothingHistoryBytes(10) = 912);
  Limit := (High(SizeInt) div 48 + 1) div 2;
  AssertTrue(Filter.SmoothingHistoryBytes(Limit) = (2*Limit-1)*48);
  Reject(Limit+1);
  Reject(High(SizeInt));
  Reject(-1);
  SameState(Filter, Tracker);
  Filter := Walk(1);
  AssertTrue(Filter.SmoothingHistoryBytes(2) = 48);
end;

procedure TTestKalmanSmoothing.TestInvalidInterval;
var
  Filter: TMultivariateKalmanFilter;
  Data: IDenseDoubleMatrix;
  Masks: TKalmanObservationMasks;
  Previous: TKalmanSmoothingResult;

  procedure Reject(Masked: Boolean);
  begin
    try
      if Masked then Previous := Filter.SmoothMasked(Data, Masks)
      else Previous := Filter.Smooth(Data);
      Fail('Invalid interval accepted');
    except
      on E: EStateSpaceError do AssertTrue(E.Message <> '');
    end;
    SameState(Filter, Tracker);
    Near(KSSingle[0].Mean[0], Previous.StateMeans[0,0]);
    Near(KSSingle[0].Covariance[0], Previous.StateCovariances[0][0,0]);
  end;

begin
  Filter := Tracker;
  Inputs(KSSingle, Data, Masks);
  Previous := Filter.SmoothMasked(Data, Masks);
  Data := nil;
  Reject(False);
  Reject(True);
  Data := TDenseDoubleMatrix.Zeros(0, 2);
  Reject(False);
  Reject(True);
  Inputs(KSDropout, Data, Masks);
  Data[High(Masks),0] := Infinity;
  Reject(False);
  Reject(True);
  Data[High(Masks),0] := NaN;
  Reject(True);
  Inputs(KSDropout, Data, Masks);
  SetLength(Masks[High(Masks)], 2);
  Reject(True);
  SetLength(Masks, Length(Masks)-1);
  Reject(True);
  Masks := nil;
  Reject(True);
end;

procedure TTestKalmanSmoothing.TestSingularPrediction;
var
  Filter: TMultivariateKalmanFilter;
  Data: IDenseDoubleMatrix;
  Actual: TKalmanSmoothingResult;
begin
  Filter := Walk(0);
  Data := TDenseDoubleMatrix.FromValues(1, 1, [4]);
  Actual := Filter.Smooth(Data);
  AssertTrue(Actual.StateCovariances[0][0,0] = 0);
  Data := TDenseDoubleMatrix.FromValues(2, 1, [4, 6]);
  try
    Actual := Filter.Smooth(Data);
    Fail('Expected singular backward solve');
  except
    on E: EStateSpaceError do AssertTrue(Pos('backward', E.Message) > 0);
  end;
  AssertEquals(1, Actual.StateMeans.Rows);
  SameState(Filter, Walk(0));
end;

procedure TTestKalmanSmoothing.TestPredictionOverflow;
var
  Filter: TMultivariateKalmanFilter;
  Model: TMultivariateKalmanConfiguration;
  Data, UnitValue: IDenseDoubleMatrix;
begin
  { P0 is zero. Process noise after the first prediction makes A*P*A'
    overflow on the second row, after the first correction succeeded. }
  UnitValue := TDenseDoubleMatrix.FromValues(1, 1, [1]);
  Model := TMultivariateKalmanConfiguration.Create(
    TDenseDoubleMatrix.FromValues(1, 1, [1e200]), UnitValue, UnitValue, UnitValue);
  Filter := TMultivariateKalmanFilter.Create(Model, TDoubleArray.Create(0),
    TDenseDoubleMatrix.Zeros(1, 1));
  Data := TDenseDoubleMatrix.Zeros(2, 1);
  try
    Filter.Smooth(Data);
    Fail('Expected nonfinite prediction rejection');
  except
    on E: EStateSpaceError do AssertTrue(E.Message <> '');
  end;
  AssertTrue(Filter.StateMean[0] = 0);
  AssertTrue(Filter.StateCovariance[0,0] = 0);
end;

initialization
  RegisterTest(TTestKalmanSmoothing);
end.
