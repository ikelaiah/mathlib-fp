unit VectorPrototype;

{$mode objfpc}{$H+}{$J-}

{ Standalone experiments. Never linked by the library. }
interface

uses
  AlgebraLib.VectorKernels;

type
  TScan = (Separate, Combined, Resumed);
  TTransform = (Sine, Exponential, Logarithm, SquareRoot);

procedure Calibrate(Scan: TScan; const Gain: Double; const X, Y: TRealVector;
  var D: TRealVector);
procedure TransformInto(Op: TTransform; const X: TRealVector; var D: TRealVector);
function Transform(Op: TTransform; const X: TRealVector): TRealVector;

function ReducedSin(const X: Double): Double;
function NonFinite(const X: Double): Boolean; inline;
function NeedsRTL(const X: Double): Boolean; inline;

implementation

uses Math;

{ For |X| <= 65536, K fits in 15 bits. Split pi after fractional bits
  32, 66 and 101 so each of the first three products fits in binary64.
  Subtract the high parts first, keeping a small remainder near k*pi. }
function ReducedSin(const X: Double): Double;
const
  P1: Double = 3.14159265346825122833251953125;
  P2: Double = 1.2154201012607931953191098273237003013e-10;
  P3: Double = 4.0445324974223329115919912473103414036e-21;
  P4: Double = 1.69568553207377992879174029387734038e-31;
var
  K: Integer;
  R: Double;
begin
  if Abs(X) <= Pi/2 then Exit(System.Sin(X));
  K := Round(X / Pi);
  R := ((X - K * P1) - K * P2) - K * P3;
  Result := System.Sin(R - K * P4);
  if Odd(K) then Result := -Result;
end;

function NonFinite(const X: Double): Boolean; inline;
const
  Mask = QWord($7ff0000000000000);
var
  Bits: QWord absolute X;
begin
  Result := (Bits and Mask) = Mask;
end;

function NeedsRTL(const X: Double): Boolean; inline;
var
  Raw: QWord absolute X;
  Bits: QWord;
begin
  Bits := Raw and QWord($7fffffffffffffff);
  Result := (Bits >= QWord($7ff0000000000000)) or
    ((Bits <> 0) and (Bits < QWord($0010000000000000)));
end;

function Ordinary(const X: TRealVector): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(X) do
    if NeedsRTL(X[I]) then Exit(False);
  Result := True;
end;

procedure CheckTail(const X: TRealVector; First: Integer);
var
  I: Integer;
begin
  for I := First to High(X) do
    if IsNan(X[I]) or IsInfinite(X[I]) then
      raise EVectorError.Create('AxpyInto: vector values must be finite.');
end;

function OrdinaryPair(const X, Y: TRealVector; Resume: Boolean): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(X) do
    if NeedsRTL(X[I]) or NeedsRTL(Y[I]) then
    begin
      if not Resume then Exit(False);
      { The prefixes contain only normal numbers and zeros. Check the
        remaining tails in the original operand order before any write. }
      CheckTail(X, I);
      CheckTail(Y, I);
      Break;
    end;
  Result := True;
end;

procedure Calibrate(Scan: TScan; const Gain: Double; const X, Y: TRealVector;
  var D: TRealVector);
var
  I: Integer;
  Fast: Boolean;
begin
  Fast := Length(X) = Length(Y);
  if Fast then
    case Scan of
      Separate: Fast := Ordinary(X) and Ordinary(Y);
      Combined, Resumed: Fast := OrdinaryPair(X, Y, Scan = Resumed);
    end;
  { Restart in the original order before writing anything. In particular,
    an early Y exception must never hide a later invalid X. }
  if not Fast or NeedsRTL(Gain) then
  begin
    TVectorKit.AxpyInto(Gain, X, Y, D);
    Exit;
  end;
  if Length(D) <> Length(X) then SetLength(D, Length(X));
  for I := 0 to High(X) do D[I] := Gain * X[I] + Y[I];
end;

procedure TransformInto(Op: TTransform; const X: TRealVector; var D: TRealVector);
const
  { Last binary64 input below ln(MaxDouble). }
  MaxLog: Double = 709.78271289338397;
var
  I: Integer;
begin
  for I := 0 to High(X) do
  begin
    if NonFinite(X[I]) then raise EVectorError.Create('Nonfinite input');
    case Op of
      Sine: if Abs(X[I]) > 65536 then raise EVectorError.Create('Sine range');
      Exponential: if X[I] > MaxLog then raise EVectorError.Create('Overflow');
      Logarithm: if X[I] <= 0 then raise EVectorError.Create('Log domain');
      SquareRoot: if X[I] < 0 then raise EVectorError.Create('Root domain');
    end;
  end;
  if Length(X) <> Length(D) then SetLength(D, Length(X));
  case Op of
    Sine: for I := 0 to High(X) do D[I] := ReducedSin(X[I]);
    Exponential: for I := 0 to High(X) do D[I] := System.Exp(X[I]);
    Logarithm: for I := 0 to High(X) do D[I] := System.Ln(X[I]);
    SquareRoot: for I := 0 to High(X) do D[I] := System.Sqrt(X[I]);
  end;
end;

function Transform(Op: TTransform; const X: TRealVector): TRealVector;
begin
  Result := nil;
  TransformInto(Op, X, Result);
end;

end.
