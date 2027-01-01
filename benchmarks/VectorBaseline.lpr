program VectorBaseline;

{$mode objfpc}{$H+}{$J-}

uses
  SysUtils, Math, AlgebraLib.VectorKernels, BenchmarkAllocations;

type
  TMethod = (Add, AddInto, Chain, ChainInto, AxpyInto, LoopOnly, CheckedLoop, BitsLoop);
const
  Names: array[TMethod] of string =
    ('add', 'add_into', 'chain', 'chain_into', 'axpy_into', 'loop_only', 'checked_loop', 'bits_loop');
  Factor = 1.5;
var
  X, Y, Temp, Dest: TRealVector;

{ Keep both validation passes and destination semantics for these
  benchmark-only loops. Inspect binary64 exponent bits via Move. }
procedure Validate(const V: TRealVector; Bits: Boolean);
var
  I: SizeInt;
  Word64: QWord;
const
  ExponentMask = QWord($7FF0000000000000);
begin
  for I := 0 to High(V) do
    if Bits then
    begin
      Move(V[I], Word64, SizeOf(Word64));
      if (Word64 and ExponentMask) = ExponentMask then
        raise EVectorError.Create('nonfinite');
    end
    else if IsNan(V[I]) or IsInfinite(V[I]) then
      raise EVectorError.Create('nonfinite');
end;

procedure CheckValidator;
var
  Values: TRealVector;
  I: Integer;
  Bits: Boolean;
begin
  Values := TRealVector.Create(0.0, -1.0, 1E-310, 1E308);
  for Bits := False to True do
  begin
    Validate(Values, Bits);
    for I := 1 to 3 do
    begin
      case I of
        1: Values[3] := NaN;
        2: Values[3] := Infinity;
        3: Values[3] := NegInfinity;
      end;
      try
        Validate(Values, Bits);
        raise Exception.Create('nonfinite input accepted');
      except on EVectorError do ; end;
    end;
    Values[3] := 1E308;
  end;
end;

procedure Apply(Method: TMethod);
var
  I: SizeInt;
begin
  case Method of
    Add: Dest := TVectorKit.Add(X, Y);
    AddInto: TVectorKit.AddInto(X, Y, Dest);
    Chain: Dest := TVectorKit.Add(TVectorKit.Scale(X, Factor), Y);
    ChainInto:
      begin
        TVectorKit.ScaleInto(X, Factor, Temp);
        TVectorKit.AddInto(Temp, Y, Dest);
      end;
    AxpyInto: TVectorKit.AxpyInto(Factor, X, Y, Dest);
    LoopOnly, CheckedLoop, BitsLoop:
      begin
        if Method <> LoopOnly then
        begin
          Validate(X, Method = BitsLoop);
          Validate(Y, Method = BitsLoop);
        end;
        for I := 0 to High(X) do Dest[I] := Factor * X[I] + Y[I];
      end;
  end;
end;

procedure Check(Method: TMethod);
var
  I: SizeInt;
  A: Double;
begin
  A := Factor;
  if Method in [Add, AddInto] then A := 1;
  if Length(Dest) <> Length(X) then raise Exception.Create('wrong length');
  for I := 0 to High(X) do
    if Dest[I] <> A * X[I] + Y[I] then
      raise Exception.CreateFmt('%s mismatch at %d', [Names[Method], I]);
end;

function TimeBatch(Method: TMethod; Reps: Integer): QWord;
var
  I: Integer;
  Start: QWord;
begin
  Start := GetTickCount64;
  for I := 1 to Reps do Apply(Method);
  Result := GetTickCount64 - Start;
end;

var
  N, I, J, Batch: Integer;
  M: TMethod;
  Calls, Bytes: array[TMethod] of QWord;
  Repeats: array[TMethod] of Integer;
  Elapsed: QWord;
begin
  CheckValidator;
  N := StrToInt(ParamStr(1));
  if (N < 1024) or (N > 10000000) then raise Exception.Create('unsupported length');
  SetLength(X, N);
  SetLength(Y, N);
  SetLength(Temp, N);
  SetLength(Dest, N);
  for I := 0 to N - 1 do
  begin
    X[I] := (I mod 1024 - 512) / 512.0;
    Y[I] := (I mod 257 - 128) / 128.0;
  end;
  for M := Low(TMethod) to High(TMethod) do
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
    Bytes[M] := PeakExtraBytes;
    Repeats[M] := 1;
    while TimeBatch(M, Repeats[M]) < 40 do Repeats[M] := Repeats[M] * 2;
  end;
  for Batch := 0 to Ord(High(TMethod)) do
    for J := 0 to Ord(High(TMethod)) do
    begin
      M := TMethod((Batch + J) mod (Ord(High(TMethod)) + 1));
      Elapsed := TimeBatch(M, Repeats[M]);
      Check(M);
      WriteLn(Names[M], ' ', Calls[M], ' ', Bytes[M], ' ', Repeats[M], ' ', Elapsed);
    end;
end.
