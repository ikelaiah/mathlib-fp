program MultiAxisFeasibility;

{$mode objfpc}{$H+}{$J-}

uses
  {$ifdef windows}Windows,{$else}{$ifdef linux}BaseUnix, Linux,{$endif}{$endif}
  SysUtils, BenchmarkAllocations, MathBase.SharedTypes, AlgebraLib.DenseMatrices, AlgebraLib.NDArrays;

function SingleAxis(const A: TDoubleNDArray; Axis, Op: SizeInt;
  Keep: Boolean = False): TDoubleNDArray;
begin
  case Op of
    0: Result := A.Sum(Axis, Keep);
    1: Result := A.Mean(Axis, Keep);
    2: Result := A.PopulationVariance(Axis, Keep);
    3: Result := A.SampleVariance(Axis, Keep);
    4: Result := A.PopulationStandardDeviation(Axis, Keep);
    5: Result := A.SampleStandardDeviation(Axis, Keep);
    else raise Exception.Create('Invalid selector');
  end;
end;

function MultiAxis(const A: TDoubleNDArray; const Axes: array of SizeInt;
  Keep: Boolean; Op: SizeInt): TDoubleNDArray;
begin
  {$ifdef PUBLIC_API}
  case Op of
    0: Result := A.Sum(Axes, Keep);
    1: Result := A.Mean(Axes, Keep);
    2: Result := A.PopulationVariance(Axes, Keep);
    3: Result := A.SampleVariance(Axes, Keep);
    4: Result := A.PopulationStandardDeviation(Axes, Keep);
    5: Result := A.SampleStandardDeviation(Axes, Keep);
    else raise Exception.Create('Invalid selector');
  end;
  {$else}
  Result := A.ProbeReduce(Axes, Keep, Op);
  {$endif}
end;

function Same(const A, B: TDoubleNDArray): Boolean;
var
  D, E: TSizeIntArray;
  V, W: TDoubleArray;
  I: SizeInt;
begin
  D := A.Shape;
  E := B.Shape;
  if Length(D) <> Length(E) then Exit(False);
  for I := 0 to High(D) do if D[I] <> E[I] then Exit(False);
  V := A.ToArray;
  W := B.ToArray;
  Result := (Length(V) = 0) or CompareMem(@V[0], @W[0], Length(V) * SizeOf(Double));
end;

procedure Emit(const A: TDoubleNDArray);
var
  D: TSizeIntArray;
  V: TDoubleArray;
  I: SizeInt;
  Bits: QWord;
begin
  D := A.Shape;
  V := A.ToArray;
  Write(Length(D));
  for I := 0 to High(D) do Write(' ', D[I]);
  for I := 0 to High(V) do
  begin
    Move(V[I], Bits, SizeOf(Bits));
    Write(' ', IntToHex(Bits, 16));
  end;
  WriteLn;
end;

procedure Probe;
var
  Rank, Count, N, I, Op, Keep: SizeInt;
  D, Axes, Reversed: TSizeIntArray;
  V: TDoubleArray;
  Bits: QWord;
  Token: string;
  A, B, C: TDoubleNDArray;
  Failed, OtherFailed: Boolean;
begin
  Read(Rank, Count, N);
  SetLength(D, Rank);
  SetLength(Axes, Count);
  SetLength(Reversed, Count);
  for I := 0 to High(D) do Read(D[I]);
  for I := 0 to High(Axes) do
  begin
    Read(Axes[I]);
    Reversed[Count - 1 - I] := Axes[I];
  end;
  ReadLn;
  { N = -1 sends an uninitialized record. }
  A := Default(TDoubleNDArray);
  if N >= 0 then
  begin
    SetLength(V, N);
    for I := 0 to High(V) do
    begin
      ReadLn(Token);
      Bits := StrToQWord('$' + Token);
      Move(Bits, V[I], SizeOf(Bits));
    end;
    A := TDoubleNDArray.FromValues(D, V);
  end;
  for Keep := 0 to 1 do
    for Op := 0 to 5 do
    begin
      Failed := False;
      try
        B := MultiAxis(A, Axes, Keep = 1, Op);
      except
        on ENDArrayError do Failed := True;
      end;
      OtherFailed := False;
      try
        if Count = 1 then C := SingleAxis(A, Axes[0], Op, Keep = 1)
        else C := MultiAxis(A, Reversed, Keep = 1, Op);
      except
        on ENDArrayError do OtherFailed := True;
      end;
      if (Failed <> OtherFailed) or (not Failed and not Same(B, C)) then
        raise Exception.Create('Axis order or single-axis discrepancy');
      if Failed then WriteLn('error') else Emit(B);
    end;
end;

procedure CheckTrials;
var
  A, Rows, Centered, Means: TDoubleNDArray;
  Op: SizeInt;
begin
  A := TDoubleNDArray.FromValues([2,3,2],
    [2,8, 2,5, 1.5,3, 14,20, 8,11, 4.5,6]);
  Rows := A.PermuteAxes([1,0,2]).Reshape([3,4]);
  for Op := 0 to 5 do
    if not Same(MultiAxis(A, [0,2], False, Op), SingleAxis(Rows, 1, Op)) then
      raise Exception.Create('Trial statistics differ from 2.28');
  Means := MultiAxis(A, [0,2], True, 1);
  Centered := A.Subtract(Means);
  if not Same(Centered, TDoubleNDArray.FromValues([2,3,2],
    [-9,-3, -4.5,-1.5, -2.25,-0.75, 3,9, 1.5,4.5, 0.75,2.25])) then
    raise Exception.Create('Trial centering');
  if not Same(A.PopulationVariance(2).Mean(0),
    TDoubleNDArray.FromValues([3], [9,2.25,0.5625])) then
    raise Exception.Create('Within-trial variances');
end;

function Milliseconds: Double;
{$ifdef windows}
var
  T, Frequency: Int64;
begin
  if not QueryPerformanceFrequency(Frequency) or not QueryPerformanceCounter(T) then
    raise Exception.Create('Performance counter unavailable');
  Result := Double(T) * 1000 / Frequency;
end;
{$else}
{$ifdef linux}
var
  T: TTimeSpec;
begin
  if clock_gettime(CLOCK_MONOTONIC, @T) <> 0 then
    raise Exception.Create('Monotonic clock unavailable');
  Result := Double(Int64(T.tv_sec) * 1000000000 + T.tv_nsec) / 1000000;
end;
{$else}
begin
  Result := GetTickCount64;
end;
{$endif}
{$endif}


type
  TPath = (Direct, Grouped, InnerFirst, OuterFirst);
const
  PathName: array[TPath] of string = ('direct', 'grouped', 'inner', 'outer');
  OpName: array[0..5] of string = ('sum', 'mean', 'var', 'var1', 'std', 'std1');

procedure Profile(Separated: Boolean; Trials, Channels, Samples: SizeInt);
var
  A, B, Expected: TDoubleNDArray;
  D, Axes: TSizeIntArray;
  V: TDoubleArray;
  I, J, Pass, Op, Paths, Repeats: SizeInt;
  Path: TPath;
  Started, Elapsed: Double;

  procedure Run;
  begin
    case Path of
      Direct: B := MultiAxis(A, Axes, False, Op);
      Grouped:
        if Separated then
          B := SingleAxis(A.PermuteAxes([1,0,2]).Reshape([Channels, Trials * Samples]), 1, Op)
        else B := SingleAxis(A.Reshape([Channels, Trials * Samples]), 1, Op);
      InnerFirst: B := A.Mean(2).Mean(Axes[0]);
      OuterFirst: B := A.Mean(Axes[0]).Mean(1);
    end;
  end;

begin
  if Separated then
  begin
    D := TSizeIntArray.Create(Trials, Channels, Samples);
    Axes := TSizeIntArray.Create(0, 2);
  end
  else
  begin
    D := TSizeIntArray.Create(Channels, Trials, Samples);
    Axes := TSizeIntArray.Create(1, 2);
  end;
  SetLength(V, Trials * Samples * Channels);
  for I := 0 to High(V) do V[I] := ((I * 37) mod 251 - 123) / 8;
  A := TDoubleNDArray.FromValues(D, V);
  Repeats := 1048576 div Length(V);
  V := nil;
  for Op := 0 to 5 do
  begin
    Path := Grouped;
    Run;
    Expected := B;
    Paths := 2 + 2 * Ord(Op = 1);
    for Pass := 0 to 4 do
      for J := 0 to Paths - 1 do
      begin
        Path := TPath((Pass + J) mod Paths);
        B := Default(TDoubleNDArray);
        BeginAllocationCount(True);
        try
          Run;
        finally
          EndAllocationCount;
        end;
        if not Same(B, Expected) then raise Exception.Create('Profile result');
        if (Path = Direct) and ((AllocationCalls > 10) or
          (PeakExtraBytes > PtrUInt(Channels * SizeOf(Double) + 1024))) then
          raise Exception.Create('Rank-three storage bound');
        Started := Milliseconds;
        for I := 1 to Repeats do Run;
        Elapsed := Milliseconds - Started;
        WriteLn(Ord(Separated), ' ', Trials, ' ', Channels, ' ', Samples, ' ', OpName[Op],
          ' ', PathName[Path], ' ', PeakExtraBytes, ' ', AllocationCalls,
          ' ', Elapsed / Repeats);
      end;
  end;
end;

var
  Separated: Boolean;
begin
  if ParamStr(1) = '--profile' then
  begin
    for Separated := False to True do
    begin
      Profile(Separated, 16, 8, 1024);
      Profile(Separated, 16, 8, 8192);
      Profile(Separated, 16, 64, 1024);
    end;
    Profile(True, 65536, 8, 2);
  end
  else
  begin
    while not EOF do Probe;
    if ParamStr(1) <> '--fault' then CheckTrials;
  end;
end.
