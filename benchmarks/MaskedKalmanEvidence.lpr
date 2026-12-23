program MaskedKalmanEvidence;

{$mode objfpc}{$H+}{$J-}

uses
  {$ifdef windows}Windows,{$else}BaseUnix, Linux,{$endif}
  SysUtils, Math, MathBase.SharedTypes, AlgebraLib.DenseMatrices, TimeSeriesLib.StateSpace;

{$I MaskedKalmanFixtures.inc}

type
  TMode = (Legacy, Full, Dropout, Stream, Gap);

var
  Mode: TMode;
  Initial: TMultivariateKalmanFilter;
  Data: IDenseDoubleMatrix;
  Masks: TKalmanObservationMasks;
  Frequency: Int64;

function Tick: Int64;
{$ifdef windows}
begin
  QueryPerformanceCounter(Result);
end;
{$else}
var
  T: TTimeSpec;
begin
  if clock_gettime(CLOCK_MONOTONIC, @T) <> 0 then
    raise Exception.Create('clock_gettime failed');
  Result := Int64(T.tv_sec) * 1000000000 + T.tv_nsec;
end;
{$endif}

procedure Prepare(Rows: Integer);
var
  Model: TMultivariateKalmanConfiguration;
  I, J, K: Integer;
begin
  Model := TMultivariateKalmanConfiguration.Create(
    TDenseDoubleMatrix.FromValues(2, 2, MKTransition),
    TDenseDoubleMatrix.FromValues(3, 2, MKObservation),
    TDenseDoubleMatrix.FromValues(2, 2, MKProcessNoise),
    TDenseDoubleMatrix.FromValues(3, 3, MKMeasurementNoise));
  Initial := TMultivariateKalmanFilter.Create(Model,
    TDoubleArray.Create(MKInitialMean[0], MKInitialMean[1]),
    TDenseDoubleMatrix.FromValues(2, 2, MKInitialCovariance));
  Data := TDenseDoubleMatrix.Zeros(Rows, 3);
  SetLength(Masks, Rows);
  for I := 0 to Rows-1 do
  begin
    K := I mod Length(MKDropout);
    SetLength(Masks[I], 3);
    for J := 0 to 2 do
    begin
      Masks[I][J] := (Mode in [Legacy, Full]) or
        ((Mode <> Gap) and MKDropout[K].Mask[J]);
      if Masks[I][J] then Data[I,J] := MKComplete[K].Measurement[J]
      else Data[I,J] := NaN;
    end;
  end;
end;

procedure Measure(First: Boolean);
var
  F: TMultivariateKalmanFilter;
  Plain: TMultivariateKalmanSeriesResult;
  Batch: TMaskedKalmanSeriesResult;
  Step: TMaskedKalmanStep;
  Y, Mean: TDoubleArray;
  P: IDenseDoubleMatrix;
  Before, After: TFPCHeapStatus;
  Total: Double;
  I, J: Integer;
  Start, Elapsed: Int64;
begin
  F := Initial;
  SetLength(Y, 3);
  Total := 0;
  Before := GetFPCHeapStatus;
  Start := Tick;
  case Mode of
    Legacy:
      begin
        Plain := F.Process(Data);
        Total := Plain.LogLikelihood;
      end;
    Stream:
      for I := 0 to Data.Rows-1 do
      begin
        for J := 0 to 2 do Y[J] := Data[I,J];
        F.Predict;
        Step := F.UpdateMasked(Y, Masks[I]);
        Total := Total + Step.Values.LogLikelihood;
      end;
    else
      Batch := F.ProcessMasked(Data, Masks);
      Total := Batch.LogLikelihood;
  end;
  Elapsed := Tick - Start;
  After := GetFPCHeapStatus;
  if F.StateSize <> 6 then raise Exception.Create('state size');
  if First then
  begin
    Mean := F.StateMean;
    P := F.StateCovariance;
    WriteLn(Before.CurrHeapUsed, ' ', Before.MaxHeapUsed, ' ',
      After.CurrHeapUsed, ' ', After.MaxHeapUsed);
    WriteLn(Total, ' ', Mean[0], ' ', Mean[1], ' ', P[0,0], ' ', P[0,1],
      ' ', P[1,0], ' ', P[1,1]);
  end
  else
    WriteLn(Elapsed * 1000.0 / Frequency:0:6);
end;

var
  I, Rows: Integer;
begin
  if ParamCount <> 2 then Halt(1);
  Val(ParamStr(1), Mode, I);
  if I <> 0 then Halt(1);
  Rows := StrToInt(ParamStr(2));
  if Rows < 1 then Halt(1);
  {$ifdef windows}
  QueryPerformanceFrequency(Frequency);
  {$else}
  Frequency := 1000000000;
  {$endif}
  Prepare(Rows);
  { First pass captures the high-water mark before any other trial.
    Returning releases every result before starting the next call. }
  Measure(True);
  for I := 1 to 5 do Measure(False);
end.
