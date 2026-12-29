program KalmanSmoothingFeasibility;

{ Test-only fixed-interval experiment using the public 2.21 filter. }
{$mode objfpc}{$H+}{$J-}

uses
  SysUtils, Math, MathBase.SharedTypes, AlgebraLib.DenseMatrices,
  AlgebraLib.DenseKernels, AlgebraLib.DenseSolvers, TimeSeriesLib.StateSpace;

{$I ../tests/KalmanSmoothingFixtures.inc}

const
  Budget = 1e-11;

type
  TState = record
    Mean: TDoubleArray;
    Covariance: IDenseDoubleMatrix;
  end;
  THistory = array of TState;
  TSample = record
    Reading: TDoubleArray;
    Mask: TKalmanObservationMask;
  end;
  TSamples = array of TSample;

var
  WorstMean, WorstCovariance, WorstScaled: Double;

procedure Check(OK: Boolean; const Message: string);
begin
  if not OK then raise Exception.Create(Message);
end;

function Tracker(out Transition: IDenseDoubleMatrix;
  Singular: Boolean = False): TMultivariateKalmanFilter;
var
  Model: TMultivariateKalmanConfiguration;
  Noise: IDenseDoubleMatrix;
begin
  Transition := TDenseDoubleMatrix.FromValues(2, 2, KSTransition);
  Noise := TDenseDoubleMatrix.FromValues(2, 2, KSProcessNoise);
  if Singular then
  begin
    Transition := TDenseDoubleMatrix.Zeros(2, 2);
    Noise := TDenseDoubleMatrix.Zeros(2, 2);
  end;
  Model := TMultivariateKalmanConfiguration.Create(Transition,
    TDenseDoubleMatrix.FromValues(3, 2, KSObservation), Noise,
    TDenseDoubleMatrix.FromValues(3, 3, KSMeasurementNoise));
  Result := TMultivariateKalmanFilter.Create(Model,
    TDoubleArray.Create(KSInitialMean[0], KSInitialMean[1]),
    TDenseDoubleMatrix.FromValues(2, 2, KSInitialCovariance));
end;

function Samples(const Reference: array of TSmoothingReference;
  Count: SizeInt): TSamples;
var
  I, J, K: SizeInt;
begin
  Result := nil;
  SetLength(Result, Count);
  for I := 0 to Count-1 do
  begin
    K := I mod Length(Reference);
    SetLength(Result[I].Reading, 3);
    SetLength(Result[I].Mask, 3);
    for J := 0 to 2 do
    begin
      Result[I].Reading[J] := Reference[K].Measurement[J];
      Result[I].Mask[J] := Reference[K].Mask[J];
    end;
  end;
end;

function Snapshot(const Filter: TMultivariateKalmanFilter): TState;
begin
  Result.Mean := Filter.StateMean;
  Result.Covariance := Filter.StateCovariance;
end;

procedure Revise(var Current: TState; const Predicted, Following: TState;
  const Transition: IDenseDoubleMatrix);
var
  Gain, Delta, Correction, P: IDenseDoubleMatrix;
  I, J: SizeInt;
begin
  { Solve for the transposed gain with one right-hand side per state. }
  try
    Gain := Transpose(FactorCholesky(Predicted.Covariance).Solve(
      Multiply(Transition, Current.Covariance)));
  except
    on E: EDenseMatrixError do
      raise EStateSpaceError.Create('RTS backward solve failed: ' + E.Message);
  end;
  Delta := Subtract(TDenseDoubleMatrix.FromVector(Following.Mean),
    TDenseDoubleMatrix.FromVector(Predicted.Mean));
  Correction := Multiply(Gain, Delta);
  for I := 0 to High(Current.Mean) do
    Current.Mean[I] := Current.Mean[I] + Correction[I,0];
  Delta := Subtract(Following.Covariance, Predicted.Covariance);
  P := Add(Current.Covariance, Multiply(Multiply(Gain, Delta), Transpose(Gain)));
  for I := 0 to P.Rows-1 do
    for J := I+1 to P.Cols-1 do
    begin
      P[I,J] := (P[I,J]+P[J,I]) / 2;
      P[J,I] := P[I,J];
    end;
  Current.Covariance := P;
end;

function PayloadBytes(Count, StateSize: SizeInt): SizeInt;
var
  PairBytes: SizeInt;
begin
  if (Count < 0) or (StateSize <= 0) or (StateSize > High(SizeInt) div SizeOf(Double)) then
    raise EStateSpaceError.Create('Invalid history size');
  PairBytes := StateSize * SizeOf(Double);
  if Count = 0 then Exit(0);
  if Count-1 > (High(SizeInt) div PairBytes - 1) div 2 then
    raise EStateSpaceError.Create('History payload too large');
  Result := (Count + (Count-1)) * PairBytes;
end;

function Smooth(Filter: TMultivariateKalmanFilter;
  const Transition: IDenseDoubleMatrix; const Data: TSamples;
  Masked: Boolean = True): THistory;
var
  Predictions: THistory;
  I: SizeInt;
begin
  Result := nil;
  if Length(Data) = 0 then Exit;
  PayloadBytes(Length(Data), Filter.StateSize);
  SetLength(Result, Length(Data));
  SetLength(Predictions, Length(Data)-1);
  for I := 0 to High(Data) do
  begin
    Filter.Predict;
    { Prediction for row I links filtered row I-1 to smoothed row I. }
    if I > 0 then Predictions[I-1] := Snapshot(Filter);
    if Masked then Filter.UpdateMasked(Data[I].Reading, Data[I].Mask)
    else Filter.Update(Data[I].Reading);
    Result[I] := Snapshot(Filter);
  end;
  for I := High(Predictions) downto 0 do
    Revise(Result[I], Predictions[I], Result[I+1], Transition);
end;

procedure Same(const Left, Right: TState);
var
  I, J: Integer;
begin
  for I := 0 to 1 do
  begin
    Check(Left.Mean[I] = Right.Mean[I], 'Expected identical state means');
    for J := 0 to 1 do
      Check(Left.Covariance[I,J] = Right.Covariance[I,J],
        'Expected identical state covariances');
  end;
end;

procedure Compare(Actual, Expected: Double; var Worst: Double);
var
  Error, Scaled: Double;
begin
  Check(not (IsNan(Actual) or IsInfinite(Actual)), 'Nonfinite result');
  Error := Abs(Actual - Expected);
  Scaled := Error / Max(1.0, Abs(Expected));
  Worst := Max(Worst, Error);
  WorstScaled := Max(WorstScaled, Scaled);
  if Scaled > Budget then
    raise Exception.CreateFmt('Outside reference budget: %.17g vs %.17g',
      [Actual, Expected]);
end;

procedure CheckPSD(const P: IDenseDoubleMatrix);
var
  Smallest: Double;
begin
  Check(Abs(P[0,1]-P[1,0]) <= Budget, 'Asymmetric covariance');
  Smallest := (P[0,0]+P[1,1]-Hypot(P[0,0]-P[1,1], P[0,1]+P[1,0])) / 2;
  Check(Smallest >= -Budget, 'Negative covariance eigenvalue');
end;

procedure Verify(const Name: string; const Reference: array of TSmoothingReference);
var
  Filter: TMultivariateKalmanFilter;
  Transition: IDenseDoubleMatrix;
  Data: TSamples;
  Actual, Hidden, Plain: THistory;
  Initial, ForwardState: TState;
  I, J, K: Integer;
  AllPresent, NoReadings: Boolean;
begin
  Filter := Tracker(Transition);
  Initial := Snapshot(Filter);
  Data := Samples(Reference, Length(Reference));
  Actual := Smooth(Filter, Transition, Data);
  Same(Snapshot(Filter), Initial);
  Check(Length(Actual) = Length(Reference), 'Wrong interval length');
  for I := 0 to High(Data) do
    for J := 0 to 2 do
      if not Data[I].Mask[J] then
        case J of
          0: Data[I].Reading[J] := NaN;
          1: Data[I].Reading[J] := Infinity;
          2: Data[I].Reading[J] := NegInfinity;
        end;
  Hidden := Smooth(Filter, Transition, Data);
  AllPresent := True;
  NoReadings := True;
  for I := 0 to High(Data) do
    for J := 0 to 2 do
    begin
      AllPresent := AllPresent and Data[I].Mask[J];
      NoReadings := NoReadings and not Data[I].Mask[J];
    end;
  if AllPresent then
  begin
    Plain := Smooth(Filter, Transition, Data, False);
    for I := 0 to High(Actual) do Same(Actual[I], Plain[I]);
  end;
  for I := 0 to High(Actual) do
  begin
    Same(Actual[I], Hidden[I]);
    Filter.Predict;
    if AllPresent then Filter.Update(Data[I].Reading)
    else if not NoReadings then Filter.UpdateMasked(Data[I].Reading, Data[I].Mask);
    ForwardState := Snapshot(Filter);
    if (I = High(Actual)) or NoReadings then Same(Actual[I], ForwardState);
    for J := 0 to 1 do
    begin
      Compare(Actual[I].Mean[J], Reference[I].Mean[J], WorstMean);
      for K := 0 to 1 do
        Compare(Actual[I].Covariance[J,K], Reference[I].Covariance[2*J+K],
          WorstCovariance);
    end;
    CheckPSD(Actual[I].Covariance);
    CheckPSD(Subtract(ForwardState.Covariance, Actual[I].Covariance));
    if (Name = 'dropout') and (I in [7, 8]) then
    begin
      Check(Abs(Actual[I].Mean[0]-ForwardState.Mean[0]) > Budget,
        'Recovery did not revise the gap');
      Check(Actual[I].Covariance[0,0] < ForwardState.Covariance[0,0],
        'No reduction in gap uncertainty');
      WriteLn('gap ', I, ' position ', ForwardState.Mean[0]:0:8, ' -> ',
        Actual[I].Mean[0]:0:8, ' variance ', ForwardState.Covariance[0,0]:0:8,
        ' -> ', Actual[I].Covariance[0,0]:0:8);
    end;
  end;
  WriteLn(Name, ' rows=', Length(Actual));
end;

procedure VerifyFailure(Singular: Boolean);
var
  Filter: TMultivariateKalmanFilter;
  Transition: IDenseDoubleMatrix;
  Initial: TState;
  Data: TSamples;
  OneRow: THistory;
begin
  Filter := Tracker(Transition, Singular);
  Initial := Snapshot(Filter);
  Data := Samples(KSDropout, Length(KSDropout));
  if Singular then
  begin
    OneRow := Smooth(Filter, Transition, Samples(KSSingle, 1));
    Check(OneRow[0].Covariance[0,0] = 0, 'Single row needs no solve');
  end
  else
    Data[High(Data)].Reading[0] := NaN;
  try
    Smooth(Filter, Transition, Data);
    raise Exception.Create('Expected failure');
  except
    on E: EStateSpaceError do
      if Singular then Check(Pos('backward', E.Message) > 0, 'Wrong solve failure')
      else Check(Pos('finite', E.Message) > 0, 'Wrong measurement failure');
  end;
  Same(Snapshot(Filter), Initial);
end;

procedure Measure(Count: SizeInt);
var
  Filter: TMultivariateKalmanFilter;
  Transition: IDenseDoubleMatrix;
  Data: TSamples;
  Before, After: TFPCHeapStatus;
  Trajectory: THistory;
begin
  Check((Count = 1000) or (Count = 10000), 'Expected 1000 or 10000 rows');
  Filter := Tracker(Transition);
  Data := Samples(KSDropout, Count);
  WriteLn('rows=', Count, ' payload=', PayloadBytes(Count, Filter.StateSize));
  Before := GetFPCHeapStatus;
  Trajectory := Smooth(Filter, Transition, Data);
  After := GetFPCHeapStatus;
  Check((Length(Trajectory) = Count) and (After.MaxHeapUsed > Before.MaxHeapUsed),
    'Invalid high-water measurement');
  WriteLn('additional peak=', After.MaxHeapUsed-Before.CurrHeapUsed,
    ' retained=', After.CurrHeapUsed-Before.CurrHeapUsed,
    ' last position=', Trajectory[Count-1].Mean[0]:0:8);
end;

begin
  if ParamCount > 0 then
  begin
    Measure(StrToInt(ParamStr(1)));
    Exit;
  end;
  Check((PayloadBytes(0, 6) = 0) and (PayloadBytes(1, 6) = 48) and
    (PayloadBytes(10, 6) = 912), 'Incorrect history size');
  try
    PayloadBytes(High(SizeInt), 6);
    raise Exception.Create('Expected size rejection');
  except
    on E: EStateSpaceError do
      Check(Pos('too large', E.Message) > 0, 'Wrong payload failure');
  end;
  Verify('empty', []);
  Verify('dropout', KSDropout);
  Verify('complete', KSComplete);
  Verify('edges', KSEdges);
  Verify('absent', KSAbsent);
  Verify('single', KSSingle);
  VerifyFailure(False);
  VerifyFailure(True);
  WriteLn('max absolute mean=', WorstMean, ' covariance=', WorstCovariance,
    ' max scaled=', WorstScaled);
  WriteLn('Kalman smoothing feasibility: PASS');
end.
