program ResamplingEvidence;
{$mode objfpc}{$H+}{$J-}

uses
  {$ifdef windows}Windows,{$else}BaseUnix, Linux,{$endif}
  SysUtils, Math, MathBase.SharedTypes, EngineeringLib.Signal,
  EngineeringLib.DSP, MathBase.Complex, BenchmarkAllocations;

procedure Check(OK: Boolean; const Reason: string);
begin
  if not OK then raise Exception.Create('FAIL: ' + Reason);
end;

procedure Same(const A, B: TDoubleArray; const Reason: string);
var
  I: SizeInt;
begin
  Check(Length(A) = Length(B), Reason + ' length');
  for I := 0 to High(A) do Check(A[I] = B[I], Reason);
end;

function Amplitude(const Y: TDoubleArray; Bin: Integer): Double;
var
  I: Integer;
  Re, Im, W: Double;
begin
  Re := 0;
  Im := 0;
  for I := 64 to 3135 do
  begin
    W := 2 * Pi * Bin * I / 32;
    Re := Re + Y[I] * Cos(W);
    Im := Im + Y[I] * Sin(W);
  end;
  Result := 2 * Hypot(Re, Im) / 3072;
end;

procedure Tones;
var
  I, K: Integer;
  X, Y, Z: TDoubleArray;
  Level, Ripple: Double;
  S: TPolyphaseResampler;
begin
  S := TPolyphaseResampler.Create(5, 3);
  Check(Abs(S.DelaySamples - 80 / 3) < 1e-12, 'fractional delay');
  S := TPolyphaseResampler.Create(2, 3);
  Check(S.DelaySamples = 16, 'integer delay');
  SetLength(X, 4801);
  X[0] := 1;
  Y := TDSPKit.ResamplePolyphase(X, 2, 3);
  for I := 0 to High(Y) do
    if I <> 16 then Check(Abs(Y[I]) < Y[16], 'impulse peak');
  for K in [1, 10..15, 17..20] do
  begin
    for I := 0 to High(X) do X[I] := Sin(2 * Pi * K * I / 48);
    Y := TDSPKit.ResamplePolyphase(X, 2, 3);
    Level := Amplitude(Y, Min(K, 32 - K));
    if K = 20 then Check(Level <= 0.002, 'alias')
    else if K in [1, 12] then Check(Abs(1 - Level) <= 0.005, 'passband');
    WriteLn(K, ' kHz amplitude=', Level:0:10);
    Z := S.ProcessBlock(Copy(X, 0, 2402));
    Z := Concat(Z, S.ProcessBlock(Copy(X, 2402, 2399)));
    Check(Length(Z) = 3201, 'split count');
    Same(Concat(Z, S.Flush), Y, 'split tone');
    S.Reset;
  end;
  for I := 0 to High(X) do X[I] := 1;
  Y := TDSPKit.ResamplePolyphase(X, 2, 3);
  Ripple := 0;
  for I := 64 to 3135 do Ripple := Max(Ripple, Abs(1 - Y[I]));
  Check(Ripple <= 0.001, 'constant ripple');
  WriteLn('steady DC ripple=', Ripple:0:10);
end;

{$define PUBLIC_API}
{$I ResamplingMeasurements.inc}

function Direct(const X: TDoubleArray): TDoubleArray;
var
  H, Expanded, Full: TDoubleArray;
  I: Integer;
begin
  H := TSignalKit.DesignFIRLowPass(7 / Double(48), 96, wtHamming);
  SetLength(Expanded, 2 * High(X) + 1);
  for I := 0 to High(X) do Expanded[2 * I] := X[I];
  Full := TSignalKit.ApplyFIRFilter(Expanded, H);
  Result := nil;
  SetLength(Result, High(Full) div 3 + 1);
  for I := 0 to High(Result) do Result[I] := Full[3 * I] * 2;
end;

procedure CompareBatch(Frequency: Int64);
const
  Repeats = 50;
var
  X, A, B: TDoubleArray;
  I: Integer;
  Start, Middle, Finish: Int64;
  Error: Double;
begin
  SetLength(X, 4801);
  for I := 0 to High(X) do X[I] := Cos(I * 0.17);
  Start := Tick;
  for I := 1 to Repeats do A := Direct(X);
  Middle := Tick;
  for I := 1 to Repeats do B := TDSPKit.ResamplePolyphase(X, 2, 3);
  Finish := Tick;
  Check((Length(A) = 3233) and (Length(A) = Length(B)), 'batch length');
  Error := 0;
  for I := 0 to High(A) do Error := Max(Error, Abs(A[I] - B[I]));
  Check(Error <= 1e-11, 'full convolution');
  WriteLn('batch direct/polyphase ns per output=',
    (Middle-Start)*1e9/Frequency/Repeats/Length(A):0:1, '/',
    (Finish-Middle)*1e9/Frequency/Repeats/Length(B):0:1, ' error=', Error);
end;

{ Revisit the 2.22 Windows advisory with the original 65,536-point input.
  Alternate order to avoid systematically measuring one path first. }
procedure PairedFFT(Frequency: Int64);
const
  Repeats = 64;
var
  X, A, B: TComplexArray;
  I, Pair: Integer;
  Baseline, Candidate: Double;

  function Timed(Allocating: Boolean): Double;
  var
    Start: Int64;
    J: Integer;
  begin
    Start := Tick;
    for J := 1 to Repeats do
      if Allocating then B := TDSPKit.Transform(X)
      else
      begin
        A := Copy(X);
        TSignalKit.FFT(A);
      end;
    Result := (Tick - Start) * 1e3 / Frequency / Repeats;
  end;

begin
  SetLength(X, 65536);
  for I := 0 to High(X) do X[I] := TComplex.Create(Sin(I * 0.01), Cos(I * 0.03));
  A := Copy(X);
  TSignalKit.FFT(A);
  B := TDSPKit.Transform(X);
  WriteLn('counter Hz=', Frequency);
  for Pair := 1 to 6 do
  begin
    if Odd(Pair) then Baseline := Timed(False);
    Candidate := Timed(True);
    if not Odd(Pair) then Baseline := Timed(False);
    Check(Abs(A[1].Magnitude - B[1].Magnitude) <= 2e-8, 'FFT checksum');
    WriteLn('FFT baseline/candidate ms=', Baseline:0:5, '/', Candidate:0:5);
  end;
end;

var
  Frequency: Int64;
begin
  if ParamCount = 2 then Measure(ParamStr(1), StrToInt(ParamStr(2)))
  else
  begin
    {$ifdef windows}
    QueryPerformanceFrequency(Frequency);
    {$else}
    Frequency := 1000000000;
    {$endif}
    Tones;
    CompareBatch(Frequency);
    PairedFFT(Frequency);
  end;
end.
