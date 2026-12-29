unit ResamplingPrototype;

{ Test-only 2.23.0 experiment. No changes to EngineeringLib.DSP. }
{$mode objfpc}{$H+}{$J-}
{$modeswitch advancedrecords}

interface

uses
  MathBase.SharedTypes, EngineeringLib.DSP;

const
  MaxSamples = High(SizeInt) div SizeOf(Double);

type
  TProbe = record
  private
    P, Q, Offset: SizeInt;
    H, History: TDoubleArray;
    Started, Closed: Boolean;
    procedure RequireOpen;
    function Evaluate(const X: TDoubleArray; Last, Tap: SizeInt): Double;
    function Tail(Skip: SizeInt): SizeInt;
  public
    class function Create(Up, Down: SizeInt): TProbe; static;
    function Preview(N: SizeInt; Finish: Boolean = False): SizeInt;
    function Process(const X: TDoubleArray): TDoubleArray;
    function Flush: TDoubleArray;
    procedure Reset;
    function Payload: SizeInt;
    function Delay: Double;
    function UnitTaps: TDoubleArray;
  end;

function Batch(const X: TDoubleArray; Up, Down: SizeInt): TDoubleArray;

implementation

uses
  Math, SysUtils, EngineeringLib.Signal;

class function TProbe.Create(Up, Down: SizeInt): TProbe;
var
  A, B, R, I: SizeInt;
  Cutoff: Double;
begin
  Result := Default(TProbe);
  if (Up < 1) or (Down < 1) then
    raise EDSPError.Create('Positive ratio required');
  A := Up;
  B := Down;
  while B <> 0 do
  begin
    R := A mod B;
    A := B;
    B := R;
  end;
  Result.P := Up div A;
  Result.Q := Down div A;
  R := Max(Result.P, Result.Q);
  if R > 512 then raise EDSPError.Create('Reduced ratio exceeds limit');
  if R = 1 then
    Result.H := TDoubleArray.Create(1)
  else
  begin
    Cutoff := 7 / Double(16 * R);
    Result.H := TSignalKit.DesignFIRLowPass(Cutoff, 32 * R, wtHamming);
    for I := 0 to High(Result.H) do
      Result.H[I] := Result.H[I] * Result.P;
  end;
  Result.Reset;
end;

procedure TProbe.RequireOpen;
begin
  if (P = 0) or Closed then raise EDSPError.Create('Stream is not open');
end;

procedure TProbe.Reset;
var
  Zeros: TDoubleArray;
begin
  if P = 0 then raise EDSPError.Create('Uninitialized stream');
  Zeros := nil;
  SetLength(Zeros, High(H) div P);
  History := Zeros;
  Offset := 0;
  Started := False;
  Closed := False;
end;

function TProbe.Payload: SizeInt;
begin
  Result := (Length(H) + Length(History)) * SizeOf(Double);
end;

function TProbe.Delay: Double;
begin
  RequireOpen;
  Result := High(H) / Double(2 * Q);
end;

function TProbe.UnitTaps: TDoubleArray;
var
  I: SizeInt;
begin
  Result := Copy(H);
  for I := 0 to High(H) do Result[I] := Result[I] / P;
end;

function TProbe.Tail(Skip: SizeInt): SizeInt;
begin
  Result := (Length(H) - P + Q - 1 - Skip) div Q;
end;

function TProbe.Preview(N: SizeInt; Finish: Boolean): SizeInt;
var
  Whole, Small, Extra, Skip: SizeInt;
begin
  RequireOpen;
  if (N < 0) or (N > MaxSamples) then
    raise EDSPError.Create('Invalid input size');
  { Offset is the number of intermediate ticks before the next output.
    Split N into groups of Q so neither N*P nor a lifetime count is needed. }
  Whole := N div Q;
  Small := (N mod Q) * P;
  Extra := (Small + Q - 1 - Offset) div Q;
  if Finish and (Started or (N > 0)) then
  begin
    Skip := Offset + Extra * Q - Small;
    Inc(Extra, Tail(Skip));
  end;
  if Whole > (MaxSamples - Extra) div P then
    raise EDSPError.Create('Output byte size overflow');
  Result := Whole * P + Extra;
end;

function TProbe.Evaluate(const X: TDoubleArray; Last, Tap: SizeInt): Double;
var
  Value, Term: Double;
begin
  Result := 0;
  while Tap < Length(H) do
  begin
    if Last < 0 then Value := History[Length(History) + Last]
    else Value := X[Last];
    if (Abs(H[Tap]) > 1) and (Abs(Value) > MaxDouble / Abs(H[Tap])) then
      raise EDSPError.Create('Product overflow');
    Term := H[Tap] * Value;
    if ((Term > 0) and (Result > MaxDouble - Term)) or
       ((Term < 0) and (Result < -MaxDouble - Term)) then
      raise EDSPError.Create('Sum overflow');
    Result := Result + Term;
    Dec(Last);
    Inc(Tap, P);
  end;
  if IsNan(Result) or IsInfinite(Result) then
    raise EDSPError.Create('Nonfinite output');
end;

function TProbe.Process(const X: TDoubleArray): TDoubleArray;
var
  I, J, Skip, Count, Keep: SizeInt;
  Next: TDoubleArray;
begin
  Result := nil;
  Count := Preview(Length(X));
  if Length(X) = 0 then Exit;
  for I := 0 to High(X) do
    if IsNan(X[I]) or IsInfinite(X[I]) then
      raise EDSPError.Create('Nonfinite sample');
  { A copy preserves signed zero. Accumulating into +0 would lose it. }
  if P = Q then Exit(Copy(X));
  SetLength(Result, Count);
  Skip := Offset;
  J := 0;
  for I := 0 to High(X) do
  begin
    while Skip < P do
    begin
      Result[J] := Evaluate(X, I, Skip);
      Inc(J);
      Inc(Skip, Q);
    end;
    Dec(Skip, P);
  end;
  if J <> Count then raise EDSPError.Create('Incorrect block count');
  { Always detach before writing, including after a stream record copy. }
  Next := nil;
  SetLength(Next, Length(History));
  Keep := Min(Length(X), Length(Next));
  for I := 0 to High(Next) - Keep do Next[I] := History[I + Keep];
  for I := 1 to Keep do Next[Length(Next) - I] := X[Length(X) - I];
  History := Next;
  Offset := Skip;
  Started := True;
end;

function TProbe.Flush: TDoubleArray;
var
  J: SizeInt;
begin
  Result := nil;
  if Closed then Exit;
  SetLength(Result, Preview(0, True));
  for J := 0 to High(Result) do
    Result[J] := Evaluate(nil, -1, P + Offset + J * Q);
  Closed := True;
end;

function Batch(const X: TDoubleArray; Up, Down: SizeInt): TDoubleArray;
var
  Stream: TProbe;
  N: SizeInt;
  Last: TDoubleArray;
begin
  Stream := TProbe.Create(Up, Down);
  N := Stream.Preview(Length(X), True);
  Result := Stream.Process(X);
  Last := Stream.Flush;
  Result := Concat(Result, Last);
  if Length(Result) <> N then raise EDSPError.Create('Incorrect batch count');
end;

end.
