program KalmanSmoothingEvidence;

{$mode objfpc}{$H+}{$J-}

uses
  {$ifdef windows}Windows,{$else}BaseUnix, Linux,{$endif}
  SysUtils, Math, MathBase.SharedTypes, AlgebraLib.DenseMatrices, TimeSeriesLib.StateSpace,
  BenchmarkAllocations;

{$I KalmanSmoothingFixtures.inc}

type
  TMode = (Filter, Complete, Full, Dropout, Gap);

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
    TDenseDoubleMatrix.FromValues(2, 2, KSTransition),
    TDenseDoubleMatrix.FromValues(3, 2, KSObservation),
    TDenseDoubleMatrix.FromValues(2, 2, KSProcessNoise),
    TDenseDoubleMatrix.FromValues(3, 3, KSMeasurementNoise));
  Initial := TMultivariateKalmanFilter.Create(Model,
    TDoubleArray.Create(KSInitialMean[0], KSInitialMean[1]),
    TDenseDoubleMatrix.FromValues(2, 2, KSInitialCovariance));
  Data := TDenseDoubleMatrix.Zeros(Rows, 3);
  SetLength(Masks, Rows);
  for I := 0 to Rows-1 do
  begin
    K := I mod Length(KSDropout);
    SetLength(Masks[I], 3);
    for J := 0 to 2 do
    begin
      Masks[I][J] := (Mode in [Complete, Full]) or
        ((Mode <> Gap) and KSDropout[K].Mask[J]);
      if Masks[I][J] then Data[I,J] := KSComplete[K].Measurement[J]
      else Data[I,J] := NaN;
    end;
  end;
end;

procedure Measure(First: Boolean);
var
  F: TMultivariateKalmanFilter;
  Batch: TMaskedKalmanSeriesResult;
  History: TKalmanSmoothingResult;
  Before, After: TFPCHeapStatus;
  Start, Elapsed: Int64;

  procedure PrintState(I: Integer);
  var
    P: IDenseDoubleMatrix;
  begin
    if Mode = Filter then
    begin
      P := Batch.Steps[I].Values.StateCovariance;
      Write(Batch.Steps[I].Values.StateMean[0], ' ', Batch.Steps[I].Values.StateMean[1]);
    end
    else
    begin
      P := History.StateCovariances[I];
      Write(History.StateMeans[I,0], ' ', History.StateMeans[I,1]);
    end;
    WriteLn(' ', P[0,0], ' ', P[0,1], ' ', P[1,0], ' ', P[1,1]);
  end;

begin
  F := Initial;
  Before := GetFPCHeapStatus;
  if First then BeginAllocationCount;
  try
    Start := Tick;
    case Mode of
      Filter: Batch := F.ProcessMasked(Data, Masks);
      Complete: History := F.Smooth(Data);
      else History := F.SmoothMasked(Data, Masks);
    end;
    Elapsed := Tick - Start;
  finally
    if First then EndAllocationCount;
  end;
  After := GetFPCHeapStatus;
  if not First then
  begin
    WriteLn(Elapsed * 1000.0 / Frequency:0:6);
    Exit;
  end;
  WriteLn(Before.CurrHeapUsed, ' ', Before.MaxHeapUsed, ' ',
    After.CurrHeapUsed, ' ', After.MaxHeapUsed, ' ', AllocationCalls);
  if Mode = Filter then WriteLn(0)
  else WriteLn(F.SmoothingHistoryBytes(Data.Rows));
  { Row 8 is the second outage sample in the first cycle. The last row
    checks terminal parity independently of that backward correction. }
  PrintState(8);
  PrintState(Data.Rows-1);
end;

var
  I, Rows: Integer;
begin
  if ParamCount <> 2 then Halt(1);
  Val(ParamStr(1), Mode, I);
  if I <> 0 then Halt(1);
  Rows := StrToInt(ParamStr(2));
  if Rows < 10 then Halt(1);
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
