program VectorStudy;

{$mode objfpc}{$H+}{$J-}

uses
  {$ifdef windows}Windows,{$else}BaseUnix, Linux,{$endif}
  SysUtils, Math, AlgebraLib.VectorKernels, BenchmarkAllocations, VectorPrototype;

type
  TMethod = (Current, TwoPass, OnePass, ResumePass, ScalarReport, AllocReport, ReuseReport,
    FastReport, SinInto, ExpInto, LnInto, SqrtInto, SinNew, ExpNew, LnNew, SqrtNew);

const
  Names: array[TMethod] of string = ('current', 'separate', 'combined', 'resumed',
    'scalar_report', 'alloc_report', 'reuse_report', 'fast_report',
    'sin_into', 'exp_into', 'ln_into', 'sqrt_into', 'sin', 'exp', 'ln', 'sqrt');
  Gain = 1.5;
  Batches = 6;

var
  X, Y, D, Power: TRealVector;
  Frequency: Int64;

function Tick: Int64;
{$ifdef windows}
begin
  if not QueryPerformanceCounter(Result) then raise Exception.Create('QPC failed');
end;
{$else}
var
  T: TTimeSpec;
begin
  if clock_gettime(CLOCK_MONOTONIC, @T) <> 0 then raise Exception.Create('clock failed');
  Result := Int64(T.tv_sec) * 1000000000 + T.tv_nsec;
end;
{$endif}

procedure Apply(M: TMethod);
var
  I: Integer;
begin
  case M of
    Current: BaselineAxpyInto(Gain, X, Y, D);
    TwoPass: Calibrate(Separate, Gain, X, Y, D);
    OnePass: Calibrate(Combined, Gain, X, Y, D);
    ResumePass: TVectorKit.AxpyInto(Gain, X, Y, D);
    ScalarReport:
      begin
        { User loop with known valid data. No error contract. }
        for I := 0 to High(X) do D[I] := System.Ln(Gain * X[I] + Y[I]);
      end;
    AllocReport: D := Transform(Logarithm, TVectorKit.Axpy(Gain, X, Y));
    ReuseReport, FastReport:
      begin
        if M = ReuseReport then BaselineAxpyInto(Gain, X, Y, Power)
        else TVectorKit.AxpyInto(Gain, X, Y, Power);
        TransformInto(Logarithm, Power, D);
      end;
    SinInto..SqrtInto: TransformInto(TTransform(Ord(M) - Ord(SinInto)), X, D);
    SinNew..SqrtNew: D := Transform(TTransform(Ord(M) - Ord(SinNew)), X);
  end;
end;

procedure Check(M: TMethod);
var
  I: Integer;
  Expected: Double;
begin
  if Length(D) <> Length(X) then raise Exception.Create('length');
  Expected := 0;
  for I := 0 to High(X) do
  begin
    case M of
      Current..ResumePass: Expected := Gain * X[I] + Y[I];
      ScalarReport..FastReport: Expected := System.Ln(Gain * X[I] + Y[I]);
      SinInto, SinNew:
        begin
          { System.Sin and the public reduction can round differently. }
          if Abs(D[I] - System.Sin(X[I])) <= 2e-15 then Continue;
          raise Exception.CreateFmt('%s failed at %d', [Names[M], I]);
        end;
      ExpInto, ExpNew: Expected := System.Exp(X[I]);
      LnInto, LnNew: Expected := System.Ln(X[I]);
      SqrtInto, SqrtNew: Expected := System.Sqrt(X[I]);
    end;
    if D[I] <> Expected then raise Exception.CreateFmt('%s failed at %d', [Names[M], I]);
  end;
end;

function Batch(M: TMethod; Reps: Integer): Int64;
var
  I: Integer;
  Start: Int64;
begin
  Start := Tick;
  for I := 1 to Reps do Apply(M);
  Result := Tick - Start;
end;

procedure Measure(N: Integer; Placement: string);
var
  I, J, B: Integer;
  M, Last: TMethod;
  Calls, Peak: array[TMethod] of QWord;
  Reps: array[TMethod] of Integer;
  Delta: Int64;
begin
  if (N < 1) or (N > 10000000) then raise Exception.Create('unsupported size');
  SetLength(X, N);
  SetLength(Y, N);
  SetLength(D, N);
  SetLength(Power, N);
  for I := 0 to N - 1 do
  begin
    X[I] := (I mod 1024 + 1) / 512.0;
    Y[I] := (I mod 257 + 1) / 128.0;
  end;
  Last := High(M);
  if Placement <> '' then
  begin
    { Exercise the RTL suffix at different offsets without changing the
      number of valid exceptional values. }
    case Placement of
      'early': I := 0;
      'middle': I := N div 2;
      'late': I := N - 1;
    else
      raise Exception.Create('unknown subnormal placement');
    end;
    PQWord(@Y[I])^ := 1;
    Last := ResumePass;
  end;
  for M := Low(M) to Last do
  begin
    Apply(M);
    Check(M);
    BeginAllocationCount(True);
    try
      Apply(M);
    finally
      EndAllocationCount;
    end;
    Calls[M] := AllocationCalls;
    Peak[M] := PeakExtraBytes;
    if (M <= SqrtInto) and (M <> AllocReport) and
      ((Calls[M] <> 0) or (Peak[M] <> 0)) then raise Exception.Create(Names[M] + ' allocated');
    Reps[M] := 1;
    while Batch(M, Reps[M]) < Frequency div 12 do Reps[M] := 2 * Reps[M];
  end;
  for B := 0 to Batches - 1 do
    for J := 0 to Ord(Last) do
    begin
      if Odd(B) then M := TMethod(Ord(Last) - J) else M := TMethod(J);
      Delta := Batch(M, Reps[M]);
      Check(M);
      WriteLn(N, ' ', Names[M], ' ', Calls[M], ' ', Peak[M], ' ', Reps[M],
        ' ', Delta, ' ', Frequency);
    end;
end;

var
  I, First: Integer;
  Placement: string;
begin
  {$ifdef windows}
  if not QueryPerformanceFrequency(Frequency) then raise Exception.Create('frequency');
  {$else}
  Frequency := 1000000000;
  {$endif}
  Placement := '';
  First := 1;
  if (ParamStr(1) = 'early') or (ParamStr(1) = 'middle') or (ParamStr(1) = 'late') then
  begin
    Placement := ParamStr(1);
    First := 2;
  end;
  for I := First to ParamCount do Measure(StrToInt(ParamStr(I)), Placement);
end.
