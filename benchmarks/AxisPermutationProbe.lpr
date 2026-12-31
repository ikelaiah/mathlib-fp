program AxisPermutationProbe;

{$mode objfpc}{$H+}{$J-}

uses
  {$ifdef windows}Windows,{$else}{$ifdef linux}BaseUnix, Linux,{$endif}{$endif}
  SysUtils, BenchmarkAllocations, MathBase.SharedTypes,
  AlgebraLib.DenseMatrices, AlgebraLib.NDArrays;

procedure Require(OK: Boolean; const Msg: string);
begin
  if not OK then raise Exception.Create(Msg);
end;

procedure Equal(const A, B: TDoubleNDArray);
var
  X, Y: TDoubleArray;
  D, E: TSizeIntArray;
  I: SizeInt;
begin
  D := A.Shape;
  E := B.Shape;
  Require(Length(D) = Length(E), 'Rank');
  for I := 0 to High(D) do Require(D[I] = E[I], 'Extent');
  X := A.ToArray;
  Y := B.ToArray;
  Require(Length(X) = Length(Y), 'Count');
  if Length(X) > 0 then
    Require(CompareByte(X[0], Y[0], Length(X) * SizeOf(Double)) = 0, 'Bits');
end;

procedure Probe;
var
  R, M, N, I: SizeInt;
  D, Order, Inv, Cycle, Combined: TSizeIntArray;
  V: TDoubleArray;
  A, B: TDoubleNDArray;
  Bits: QWord;
  Token: string;
begin
  Read(R, M, N);
  SetLength(D, R);
  SetLength(Order, M);
  SetLength(V, N);
  for I := 0 to R - 1 do Read(D[I]);
  for I := 0 to M - 1 do Read(Order[I]);
  ReadLn;
  for I := 0 to N - 1 do
  begin
    ReadLn(Token);
    Bits := StrToQWord('$' + Token);
    Move(Bits, V[I], SizeOf(Bits));
  end;
  A := TDoubleNDArray.FromValues(D, V);
  try
    B := A.PermuteAxes(Order);
  except
    on ENDArrayError do
    begin
      WriteLn('invalid');
      Exit;
    end;
  end;
  SetLength(Inv, R);
  SetLength(Cycle, R);
  SetLength(Combined, R);
  for I := 0 to R - 1 do
  begin
    Inv[Order[I]] := I;
    Cycle[I] := (I + 1) mod R;
    Combined[I] := Order[Cycle[I]];
  end;
  Equal(B.PermuteAxes(Inv), A);
  Equal(B.PermuteAxes(Cycle), A.PermuteAxes(Combined));
  D := B.Shape;
  V := B.ToArray;
  Write(B.Rank);
  for I := 0 to High(D) do Write(' ', D[I]);
  for I := 0 to High(V) do
  begin
    Move(V[I], Bits, SizeOf(Bits));
    Write(' ', IntToHex(Bits, 16));
  end;
  WriteLn;
end;

{ Independent caller-side gather. Decode output coordinates by division. }
function Gather(const A: TDoubleNDArray; const Order: TSizeIntArray): TDoubleNDArray;
var
  D, E, Coord: TSizeIntArray;
  V: TDoubleArray;
  I, J, K: SizeInt;
begin
  D := A.Shape;
  SetLength(E, Length(D));
  SetLength(Coord, Length(D));
  for J := 0 to High(E) do E[J] := D[Order[J]];
  SetLength(V, A.ElementCount);
  for I := 0 to High(V) do
  begin
    K := I;
    for J := High(E) downto 0 do
    begin
      Coord[Order[J]] := K mod E[J];
      K := K div E[J];
    end;
    V[I] := A.ValueAt(Coord);
  end;
  Result := TDoubleNDArray.FromValues(E, V);
end;

function Adjacent(const A: TDoubleNDArray; const Order: TSizeIntArray): TDoubleNDArray;
var
  Axes, Pair: TSizeIntArray;
  I, J: SizeInt;
begin
  Result := A;
  SetLength(Axes, Length(Order));
  for I := 0 to High(Axes) do Axes[I] := I;
  Pair := Copy(Axes);
  for I := 0 to High(Axes) do
  begin
    J := I;
    while Axes[J] <> Order[I] do Inc(J);
    while J > I do
    begin
      Pair[J - 1] := J;
      Pair[J] := J - 1;
      Result := Result.PermuteAxes(Pair);
      Pair[J - 1] := J - 1;
      Pair[J] := J;
      Axes[J] := Axes[J - 1];
      Dec(J);
    end;
    Axes[I] := Order[I];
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

type
  TPath = (Direct, Swaps, PublicGather, OneTrial, NativeMean);

procedure Profile(Samples: SizeInt; const Order: TSizeIntArray);
var
  A, B, Expected: TDoubleNDArray;
  M: IDenseDoubleMatrix;
  V: TDoubleArray;
  Path, FinalPath: TPath;
  I, J, Pass, Repeats: SizeInt;
  Started, Elapsed: Double;
  Limit: PtrUInt;

  procedure Run;
  var
    S, C: SizeInt;
  begin
    case Path of
      Direct: B := A.PermuteAxes(Order);
      Swaps: B := Adjacent(A, Order);
      PublicGather: B := Gather(A, Order);
      OneTrial:
        begin
          M := TDenseDoubleMatrix.Zeros(Samples, 8);
          for S := 0 to Samples - 1 do
            for C := 0 to 7 do M[S,C] := A.ValueAt([C,S,1]);
        end;
      NativeMean: B := A.Mean(1);
    end;
  end;

begin
  SetLength(V, 8 * Samples * 16);
  for I := 0 to High(V) do V[I] := I;
  A := TDoubleNDArray.FromValues([8,Samples,16], V);
  V := nil;
  Expected := Gather(A, Order);
  FinalPath := PublicGather;
  if Order[0] = 2 then FinalPath := NativeMean;
  Repeats := 8192 div Samples;
  for Pass := 0 to 4 do
    for J := 0 to Ord(FinalPath) do
    begin
      Path := TPath((J + Pass) mod (Ord(FinalPath) + 1));
      B := Default(TDoubleNDArray);
      M := nil;
      BeginAllocationCount(True);
      try
        Run;
      finally
        EndAllocationCount;
      end;
      if Path = Direct then
      begin
        Limit := 1024;
        if Order[0] <> 0 then Inc(Limit, A.ElementCount * SizeOf(Double));
        Require((PeakExtraBytes <= Limit) and (AllocationCalls <= 5), 'Direct storage');
      end;
      case Path of
        OneTrial:
          for I := 0 to Samples - 1 do
            Require(M[I,7] = (7 * Samples + I) * 16 + 1, 'Trial');
        NativeMean:
          Require(B.ValueAt([7,1]) = 7 * Samples * 16 + (Samples - 1) * 8 + 1, 'Mean');
        else Equal(B, Expected);
      end;
      Started := Milliseconds;
      for I := 1 to Repeats do Run;
      Elapsed := Milliseconds - Started;
      WriteLn(Samples, ' ', Order[0], Order[1], Order[2], ' ', Path, ' ',
        PeakExtraBytes, ' ', AllocationCalls, ' ', Elapsed / Repeats);
    end;
end;

var
  S: SizeInt;
begin
  if ParamStr(1) = '--profile' then
    for S in [1,8] do
    begin
      Profile(S * 1024, [0,1,2]);
      Profile(S * 1024, [1,0,2]);
      Profile(S * 1024, [2,1,0]);
    end
  else
    while not EOF do Probe;
end.
