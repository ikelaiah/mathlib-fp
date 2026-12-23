program TruncatedPCAEvidence;

{ The driver provides little-endian Double matrices followed by three
  held-out rows. The fit interval excludes serialization and projection. }
{$mode objfpc}{$H+}{$J-}

uses
  {$ifdef windows}Windows,{$else}BaseUnix, Linux,{$endif}
  Classes, SysUtils, AlgebraLib.DenseMatrices, MLLib.Analysis,
  TruncatedPCAPrototype;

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

procedure WriteMatrix(Stream: TStream; const A: IDenseDoubleMatrix);
var
  I, J: SizeInt;
  Value: Double;
begin
  for I := 0 to A.Rows - 1 do
    for J := 0 to A.Cols - 1 do
    begin
      Value := A[I, J];
      Stream.WriteBuffer(Value, SizeOf(Value));
    end;
end;

procedure Measure;
var
  Data, Held, Transformed: IDenseDoubleMatrix;
  Model: TPCAResult;
  Fit: TTruncatedPCAResult;
  Info: TDiagnostics;
  Stream: TFileStream;
  N, P, K, Budget: SizeInt;
  Start, Elapsed, Frequency: Int64;
  Before, After: TFPCHeapStatus;
  Partial, UseLibrary: Boolean;
  SavedSeed: LongWord;
begin
  if ParamCount <> 7 then raise Exception.Create('method input output n p k budget');
  Partial := ParamStr(1) = 'partial';
  UseLibrary := ParamStr(1) = 'library';
  if not Partial and not UseLibrary and (ParamStr(1) <> 'full') then
    raise Exception.Create('method');
  N := StrToInt(ParamStr(4));
  P := StrToInt(ParamStr(5));
  K := StrToInt(ParamStr(6));
  Budget := StrToInt(ParamStr(7));
  Data := TDenseDoubleMatrix.Zeros(N, P);
  Held := TDenseDoubleMatrix.Zeros(3, P);
  Stream := TFileStream.Create(ParamStr(2), fmOpenRead);
  try
    Stream.ReadBuffer(Data.DataPointer^, N * P * SizeOf(Double));
    Stream.ReadBuffer(Held.DataPointer^, 3 * P * SizeOf(Double));
    if Stream.Position <> Stream.Size then raise Exception.Create('input size');
  finally
    Stream.Free;
  end;
  {$ifdef windows}
  QueryPerformanceFrequency(Frequency);
  {$else}
  Frequency := 1000000000;
  {$endif}
  Info := Default(TDiagnostics);
  RandSeed := 314159;
  SavedSeed := RandSeed;
  Before := GetFPCHeapStatus;
  Start := Tick;
  try
    if UseLibrary then
      Fit := TAnalysisKit.FitTruncatedPCA(Data, K, Budget)
    else if Partial then
      Model := PartialFit(Data, K, Budget, Info)
    else
      Model := TAnalysisKit.PCA(Data, K);
    Elapsed := Tick - Start;
    After := GetFPCHeapStatus;
  finally
    if RandSeed <> SavedSeed then raise Exception.Create('global RNG changed');
  end;
  if UseLibrary then
  begin
    Transformed := TAnalysisKit.TransformTruncatedPCA(Fit.Model, Held);
    Model.Mean := Fit.Model.Mean;
    Model.Components := Fit.Model.Components;
    Model.Scores := Fit.Scores;
    Model.SingularValues := Fit.SingularValues;
    Model.ExplainedVariance := Fit.ExplainedVariance;
    Model.ExplainedRatio := Fit.ExplainedRatio;
    Info.Steps := Fit.Iterations;
    Info.Residual := Fit.RelativeResidual;
    Info.Reconstruction := Fit.RelativeReconstructionError;
  end
  else
    Transformed := Project(Model, Held);
  Stream := TFileStream.Create(ParamStr(3), fmCreate);
  try
    Stream.WriteBuffer(Info.Residual, SizeOf(Double));
    Stream.WriteBuffer(Info.Reconstruction, SizeOf(Double));
    Stream.WriteBuffer(Model.Mean[0], P * SizeOf(Double));
    Stream.WriteBuffer(Model.SingularValues[0], K * SizeOf(Double));
    Stream.WriteBuffer(Model.ExplainedVariance[0], K * SizeOf(Double));
    Stream.WriteBuffer(Model.ExplainedRatio[0], K * SizeOf(Double));
    WriteMatrix(Stream, Model.Components);
    WriteMatrix(Stream, Model.Scores);
    WriteMatrix(Stream, Transformed);
  finally
    Stream.Free;
  end;
  WriteLn('ok ', Elapsed, ' ', Frequency, ' ', Before.CurrHeapUsed,
    ' ', Before.MaxHeapUsed, ' ', After.MaxHeapUsed, ' ', Info.Steps);
end;

begin
  try
    Measure;
  except
    on E: EFitFailure do WriteLn(E.Message);
    on E: ETruncatedPCARankError do WriteLn('rank');
    on E: ETruncatedPCAConvergenceError do
      if Pos('exhausted', E.Message) > 0 then WriteLn('exhausted') else raise;
    on E: EAnalysisError do WriteLn('invalid');
  end;
end.
