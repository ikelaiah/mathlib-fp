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

procedure BaselineAxpyInto(const Alpha: Double; const X, Y: TRealVector; var Destination: TRealVector);
function NonFinite(const X: Double): Boolean; inline;
function NeedsRTL(const X: Double): Boolean; inline;

implementation

uses Math;

{ The pre-2.31 real AxpyInto control uses the original two RTL scans.
  Keep it independent of the production validator, including on fallback. }
procedure BaselineScan(const A: TRealVector);
var
  I: Integer;
begin
  for I := 0 to High(A) do
    if IsNan(A[I]) or IsInfinite(A[I]) then
      raise EVectorError.Create('AxpyInto: vector values must be finite.');
end;

procedure BaselineAxpyInto(const Alpha: Double; const X, Y: TRealVector;
  var Destination: TRealVector);
var
  I: Integer;
begin
  if Length(X) <> Length(Y) then
    raise EVectorError.Create('AxpyInto: vector lengths must match.');
  BaselineScan(X);
  BaselineScan(Y);
  if IsNan(Alpha) or IsInfinite(Alpha) then
    raise EVectorError.Create('AxpyInto: scalar must be finite.');
  if Length(Destination) <> Length(X) then SetLength(Destination, Length(X));
  for I := 0 to High(X) do Destination[I] := Alpha * X[I] + Y[I];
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

function OrdinaryPair(const X, Y: TRealVector): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(X) do
    if NeedsRTL(X[I]) or NeedsRTL(Y[I]) then Exit(False);
  Result := True;
end;

procedure Calibrate(Scan: TScan; const Gain: Double; const X, Y: TRealVector;
  var D: TRealVector);
var
  I: Integer;
  Fast: Boolean;
begin
  if Scan = Resumed then
  begin
    TVectorKit.AxpyInto(Gain, X, Y, D);
    Exit;
  end;
  Fast := Length(X) = Length(Y);
  if Fast then
    case Scan of
      Separate: Fast := Ordinary(X) and Ordinary(Y);
      Combined: Fast := OrdinaryPair(X, Y);
    end;
  { Restart in the original order before writing anything. In particular,
    an early Y exception must never hide a later invalid X. }
  if not Fast or NeedsRTL(Gain) then
  begin
    BaselineAxpyInto(Gain, X, Y, D);
    Exit;
  end;
  if Length(D) <> Length(X) then SetLength(D, Length(X));
  for I := 0 to High(X) do D[I] := Gain * X[I] + Y[I];
end;

{ Exercise the public entry points in both the numerical grid and timings. }
procedure TransformInto(Op: TTransform; const X: TRealVector; var D: TRealVector);
begin
  case Op of
    Sine: TVectorKit.SinInto(X, D);
    Exponential: TVectorKit.ExpInto(X, D);
    Logarithm: TVectorKit.LnInto(X, D);
    SquareRoot: TVectorKit.SqrtInto(X, D);
  end;
end;

function Transform(Op: TTransform; const X: TRealVector): TRealVector;
begin
  Result := nil;
  case Op of
    Sine: Result := TVectorKit.Sin(X);
    Exponential: Result := TVectorKit.Exp(X);
    Logarithm: Result := TVectorKit.Ln(X);
    SquareRoot: Result := TVectorKit.Sqrt(X);
  end;
end;

end.
