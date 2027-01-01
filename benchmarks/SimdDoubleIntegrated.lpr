program SimdDoubleIntegrated;

{ Compare two independently built library configurations. No test probe
  or forced dispatch. Scalar is the matched Phase 1 timing control. }
{$mode objfpc}{$H+}{$J-}

uses
  {$ifdef windows}Windows,{$else}cthreads, BaseUnix, Linux,{$endif}
  SysUtils, Math, AlgebraLib.DenseMatrices, AlgebraLib.DenseKernels,
  SimdDoublePrototype;

const
  Build = {$if defined(MFP_DENSE_AVX2)}'avx2'
          {$elseif defined(MFP_DENSE_SSE2)}'sse2'
          {$else}'default'{$endif};
  Workers = 4;

type
  TCall = (BlockedAPI, AutomaticAPI, ParallelAPI, ScalarControl);

{$i SimdDoubleCommon.inc}

procedure Measure(M, K, N, Run: Integer);
var
  A, B, C, Ref: TMatrix;
  Sample, Slot: Integer;
  Kind: TCall;
  Start, Stop: Int64;
  Times: array[TCall] of Double;
begin
  A := TDenseDoubleMatrix.Zeros(M, K);
  B := TDenseDoubleMatrix.Zeros(K, N);
  C := TDenseDoubleMatrix.Zeros(M, N);
  Ref := TDenseDoubleMatrix.Zeros(M, N);
  Fill(A, B);
  MultiplyInto(A, B, Ref);
  for Sample := 0 to 7 do
  begin
    for Slot := 0 to Ord(High(Kind)) do
    begin
      Kind := TCall((Slot + Sample + Run) mod (Ord(High(Kind)) + 1));
      FillChar(C.DataPointer^, M * N * SizeOf(Double), $FF);
      Start := Tick;
      case Kind of
        BlockedAPI: MultiplyBlockedInto(A, B, C);
        AutomaticAPI: MultiplyAutoInto(A, B, C);
        ParallelAPI: MultiplyParallelInto(A, B, C, Workers);
        ScalarControl: Product(Scalar, A, B, C);
      end;
      Stop := Tick;
      Times[Kind] := (Stop - Start) * 1000.0 / Frequency;
      EqualBits(Ref, C, 'integrated ' + IntToStr(Ord(Kind)));
    end;
    if Sample = 0 then Continue;
    Write('API,', Build, ',', Run, ',', M, 'x', K, 'x', N, ',', Sample,
      ',', EffectiveMultiplyWorkers(M, K, N, Workers));
    for Kind := Low(Kind) to High(Kind) do Write(',', Times[Kind]:0:6);
    WriteLn;
  end;
end;

var
  Run: Integer;
begin
  {$ifdef windows}
  QueryPerformanceFrequency(Frequency);
  {$else}
  Frequency := 1000000000;
  {$endif}
  {$ifdef MFP_DENSE_AVX2}
  if not QuadAvailable then
    raise Exception.Create('AVX2 unavailable, refusing to time fallback');
  {$endif}
  Run := StrToInt(ParamStr(1));
  Measure(64, 64, 64, Run);
  Measure(127, 129, 65, Run);
  Measure(256, 256, 256, Run);
  Measure(512, 128, 256, Run);
  Measure(128, 512, 256, Run);
end.
