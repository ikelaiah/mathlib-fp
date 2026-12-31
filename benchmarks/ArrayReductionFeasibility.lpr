program ArrayReductionFeasibility;

{ Compare the Phase 1 prototype or integrated reductions with the 2.26.0
  export-and-gather workaround on the same inputs. }
{$mode objfpc}{$H+}{$J-}

uses
  {$ifdef windows}Windows,{$else}{$ifdef linux}BaseUnix, Linux,{$endif}{$endif}
  SysUtils, TypInfo, BenchmarkAllocations, MathBase.SharedTypes,
  AlgebraLib.DenseMatrices, AlgebraLib.NDArrays, StatsLib.Stats;

type
  TLayout = record
    Shape: TSizeIntArray;
    Count, Width, Stride: SizeInt;
  end;

function Layout(const Shape: TSizeIntArray; Axis: SizeInt; Keep: Boolean): TLayout;
var
  I, J: SizeInt;
begin
  if (Axis < 0) or (Axis >= Length(Shape)) then
    raise ENDArrayError.Create('axis');
  Result.Width := Shape[Axis];
  SetLength(Result.Shape, Length(Shape) - Ord(not Keep));
  J := 0;
  Result.Count := 1;
  Result.Stride := 1;
  for I := 0 to High(Shape) do
  begin
    if (I = Axis) and not Keep then Continue;
    if I = Axis then Result.Shape[J] := 1
    else Result.Shape[J] := Shape[I];
    if Result.Shape[J] = 0 then Result.Count := 0;
    Inc(J);
  end;
  { Eliminating the only zero extent can turn a valid empty input into
    an unrepresentable output. Do this check before allocating values. }
  if Result.Count = 0 then Exit;
  for I := 0 to High(Result.Shape) do
  begin
    if Result.Count > (High(SizeInt) div SizeOf(Double)) div Result.Shape[I] then
      raise ENDArrayError.Create('size');
    Result.Count := Result.Count * Result.Shape[I];
  end;
  for I := Axis + 1 to High(Shape) do
    Result.Stride := Result.Stride * Shape[I];
end;

function Start(const L: TLayout; Index: SizeInt): SizeInt; inline;
begin
  Result := (Index div L.Stride) * L.Width * L.Stride + Index mod L.Stride;
end;

procedure AddTerm(X: Double; var Total, Correction: Double); inline;
var
  Next: Double;
begin
  Next := Total + X;
  if Abs(Total) >= Abs(X) then
    Correction := Correction + ((Total - Next) + X)
  else
    Correction := Correction + ((X - Next) + Total);
  Total := Next;
end;

function StableSum(const V: TDoubleArray; Base, N, Step: SizeInt): Double;
var
  Total, Correction: Double;
  K: SizeInt;
begin
  Total := 0;
  Correction := 0;
  for K := 0 to N - 1 do
    AddTerm(V[Base + K * Step], Total, Correction);
  Result := Total + Correction;
end;

function CenteredSquares(const V: TDoubleArray; Base, N, Step: SizeInt;
  Center: Double): Double;
var
  K: SizeInt;
  D, Residual, Remainder, Squares, Extra: Double;
begin
  Residual := 0;
  Remainder := 0;
  Squares := 0;
  Extra := 0;
  for K := 0 to N - 1 do
  begin
    D := V[Base + K * Step] - Center;
    AddTerm(D, Residual, Remainder);
    AddTerm(D * D, Squares, Extra);
  end;
  { Correct for rounding of the mean. Divide before multiplying. }
  Residual := Residual + Remainder;
  Result := (Squares + Extra) - Residual * (Residual / N);
end;

function OnlineSample(const V: TDoubleArray): Double;
var
  I: SizeInt;
  M, D, M2: Double;
begin
  M := 0;
  M2 := 0;
  for I := 0 to High(V) do
  begin
    D := V[I] - M;
    M := M + D / (I + 1);
    M2 := M2 + D * (V[I] - M);
  end;
  Result := M2 / (Length(V) - 1);
end;

procedure PrintLine(const V: TDoubleArray; Base, N, Step: SizeInt);
var
  K, Lo, Hi: SizeInt;
  Total, Average, SS: Double;
begin
  Total := StableSum(V, Base, N, Step);
  Write(Total);
  if N > 0 then
  begin
    Average := Total / N;
    Lo := 0;
    Hi := 0;
    for K := 1 to N - 1 do
    begin
      if V[Base + K * Step] < V[Base + Lo * Step] then Lo := K;
      if V[Base + K * Step] > V[Base + Hi * Step] then Hi := K;
    end;
    SS := CenteredSquares(V, Base, N, Step, Average);
    Write(' ', Average, ' ', V[Base + Lo * Step], ' ', V[Base + Hi * Step],
      ' ', Lo, ' ', Hi, ' ', SS / N, ' ', Sqrt(SS / N));
    if N > 1 then Write(' ', SS / (N - 1), ' ', Sqrt(SS / (N - 1)));
  end;
  WriteLn;
end;

procedure Probe;
var
  Shape: TSizeIntArray;
  V: TDoubleArray;
  A: TDoubleNDArray;
  L: TLayout;
  R, Axis, Keep, N, I: SizeInt;
begin
  { One line per case. The driver supplies small, finite inputs. }
  Read(R);
  SetLength(Shape, R);
  for I := 0 to R - 1 do Read(Shape[I]);
  Read(Axis, Keep, N);
  SetLength(V, N);
  for I := 0 to N - 1 do Read(V[I]);
  ReadLn;
  A := TDoubleNDArray.FromValues(Shape, V);
  try
    L := Layout(A.Shape, Axis, Keep <> 0);
  except
    on E: ENDArrayError do
    begin
      WriteLn(E.Message);
      Exit;
    end;
  end;
  Write(Length(L.Shape));
  for I := 0 to High(L.Shape) do Write(' ', L.Shape[I]);
  WriteLn(' ', L.Count);
  for I := 0 to L.Count - 1 do
    PrintLine(V, Start(L, I), L.Width, L.Stride);
  if (R = 1) and (N > 1) then
    WriteLn(TStatsKit.Sum(V), ' ', TStatsKit.Variance(V), ' ', OnlineSample(V));
end;

type
  TMethod = (ExportGather, PackedMean, DirectMean, DirectVariance,
    PublicMean, PublicVariance, PublicArgMax);

procedure Measure(const A: TDoubleNDArray; const V: TDoubleArray;
  const L: TLayout; Method: TMethod; out Y: TDoubleArray);
var
  Data, Line: TDoubleArray;
  I, K, Base: SizeInt;
  Average: Double;
begin
  Data := nil;
  Line := nil;
  SetLength(Y, L.Count);
  case Method of
    ExportGather:
      begin
        Data := A.ToArray;
        SetLength(Line, L.Width);
      end;
    PackedMean:
      begin
        { Copy the selected axis to the last position before reducing. }
        SetLength(Data, Length(V));
        for I := 0 to L.Count - 1 do
        begin
          Base := Start(L, I);
          for K := 0 to L.Width - 1 do
            Data[I * L.Width + K] := V[Base + K * L.Stride];
        end;
      end;
  end;
  for I := 0 to L.Count - 1 do
  begin
    Base := Start(L, I);
    case Method of
      ExportGather:
        begin
          for K := 0 to L.Width - 1 do Line[K] := Data[Base + K * L.Stride];
          Y[I] := TStatsKit.Mean(Line);
        end;
      PackedMean:
        Y[I] := StableSum(Data, I * L.Width, L.Width, 1) / L.Width;
      DirectMean, DirectVariance:
        begin
          Average := StableSum(V, Base, L.Width, L.Stride) / L.Width;
          if Method = DirectMean then Y[I] := Average
          else Y[I] := CenteredSquares(V, Base, L.Width, L.Stride, Average) / L.Width;
        end;
    end;
  end;
end;

procedure CheckCalibration;
const
  { The two calibrated trials from Example 62. }
  Values: array[0..11] of Double = (2,2,1.5, 8,5,3, 14,8,4.5, 20,11,6);
  Expected: array[0..5] of Double = (5,3.5,2.25, 17,9.5,5.25);
var
  A, Means, Centered: TDoubleNDArray;
  V, Y: TDoubleArray;
  L: TLayout;
  I: SizeInt;
begin
  A := TDoubleNDArray.FromValues([2, 2, 3], Values);
  V := A.ToArray;
  L := Layout(A.Shape, 1, True);
  Measure(A, V, L, DirectMean, Y);
  Means := TDoubleNDArray.FromValues(L.Shape, Y);
  Centered := A.Subtract(Means);
  for I := 0 to High(Expected) do
  begin
    if Y[I] <> Expected[I] then raise Exception.Create('Channel mean mismatch');
    if Centered.ValueAt([I div 3, 0, I mod 3]) +
       Centered.ValueAt([I div 3, 1, I mod 3]) <> 0 then
      raise Exception.Create('Trial did not center');
  end;
  { [2,3] also broadcasts, but its first dimension would index samples. }
  if A.Subtract(Means.Reshape([2, 3])).ValueAt([1, 0, 0]) <> 9 then
    raise Exception.Create('Unexpected dropped-axis behavior');
  if Centered.ValueAt([1, 0, 0]) <> -3 then
    raise Exception.Create('Unexpected retained-axis behavior');
end;

procedure CheckVariance(const L: TLayout; const V, Y: TDoubleArray);
var
  I, K, Base: SizeInt;
  X, Sum, SumSq: Int64;
  Exact: Double;
begin
  { These small integer profiles allow exact integer raw moments. }
  for I := 0 to High(Y) do
  begin
    Base := Start(L, I);
    Sum := 0;
    SumSq := 0;
    for K := 0 to L.Width - 1 do
    begin
      X := Round(V[Base + K * L.Stride]);
      Inc(Sum, X);
      Inc(SumSq, X * X);
    end;
    Exact := (L.Width * SumSq - Sum * Sum) / (L.Width * L.Width);
    if Abs(Y[I] - Exact) > 1e-12 then raise Exception.Create('Variance mismatch');
  end;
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

procedure CheckArgMax(const L: TLayout; const V: TDoubleArray; const Indices: TSizeIntArray);
var
  I, K, Base, Best: SizeInt;
begin
  if Length(Indices) <> L.Count then raise Exception.Create('Index count mismatch');
  for I := 0 to High(Indices) do
  begin
    Base := Start(L, I);
    Best := 0;
    for K := 1 to L.Width - 1 do
      if V[Base + K * L.Stride] > V[Base + Best * L.Stride] then Best := K;
    if Indices[I] <> Best then raise Exception.Create('ArgMax mismatch');
  end;
end;

procedure Profile(Samples, Axis: SizeInt; const Methods: array of TMethod);
const
  Repeats = 12;
var
  V, Y, Expected: TDoubleArray;
  A, Values: TDoubleNDArray;
  Indices: TIndexNDArray;
  L: TLayout;
  I, J, Pass: SizeInt;
  Payload: PtrUInt;
  Method: TMethod;
  Started, Elapsed: Double;

  procedure RunOnce;
  begin
    case Method of
      PublicMean: Values := A.Mean(Axis, True);
      PublicVariance: Values := A.PopulationVariance(Axis, True);
      PublicArgMax: Indices := A.ArgMax(Axis, True);
      else Measure(A, V, L, Method, Y);
    end;
  end;

begin
  SetLength(V, 8 * Samples * 16);
  for I := 0 to High(V) do V[I] := (I mod 41) - 20;
  A := TDoubleNDArray.FromValues([8, Samples, 16], V);
  L := Layout(A.Shape, Axis, True);
  Measure(A, V, L, ExportGather, Expected);
  for Pass := 0 to 4 do
    for J := 0 to High(Methods) do
    begin
      Method := Methods[(J + Pass) mod Length(Methods)];
      Y := nil;
      Values := Default(TDoubleNDArray);
      Indices := Default(TIndexNDArray);
      BeginAllocationCount(True);
      try
        RunOnce;
      finally
        EndAllocationCount;
      end;
      if Method in [PublicMean, PublicVariance, PublicArgMax] then
      begin
        if Method = PublicArgMax then Payload := L.Count * SizeOf(SizeInt)
        else Payload := L.Count * SizeOf(Double);
        if (AllocationCalls <> 2) or (PeakExtraBytes < Payload) or
           (PeakExtraBytes > Payload + 512) then
          raise Exception.CreateFmt('%s storage: %d calls, %d bytes for %d bytes of data',
            [GetEnumName(TypeInfo(TMethod), Ord(Method)), AllocationCalls, PeakExtraBytes, Payload]);
      end;
      { Export results only after removing the allocation hooks. }
      if Method in [PublicMean, PublicVariance] then Y := Values.ToArray;
      if Method = PublicArgMax then CheckArgMax(L, V, Indices.ToArray)
      else
      begin
        if Length(Y) <> L.Count then raise Exception.Create('Value count mismatch');
        if Method in [DirectVariance, PublicVariance] then CheckVariance(L, V, Y)
        else
          for I := 0 to High(Y) do
            if Y[I] <> Expected[I] then raise Exception.Create('Mean mismatch');
      end;
      Started := Milliseconds;
      for I := 1 to Repeats do RunOnce;
      Elapsed := Milliseconds - Started;
      WriteLn(Samples, ' ', Axis, ' ', Method, ' ', L.Count, ' ', PeakExtraBytes,
        ' ', AllocationCalls, ' ', Elapsed, ' ', Repeats);
    end;
end;

procedure Profiles(const Methods: array of TMethod);
begin
  Profile(1024, 1, Methods);
  Profile(8192, 0, Methods);
  Profile(8192, 1, Methods);
  Profile(8192, 2, Methods);
end;

begin
  CheckCalibration;
  if ParamStr(1) = '--profile' then
    Profiles([ExportGather, PackedMean, DirectMean, DirectVariance])
  else if ParamStr(1) = '--public-profile' then
    Profiles([ExportGather, PublicMean, PublicVariance, PublicArgMax])
  else
    while not EOF do Probe;
end.
