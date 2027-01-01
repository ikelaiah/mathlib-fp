unit AlgebraLib.VectorKernels;

{-----------------------------------------------------------------------------
 AlgebraLib.VectorKernels

 Array-vector kernels complement the established matrix-as-vector API in
 AlgebraLib.Vectors. They are intended for contiguous arrays and strided real channels.
-----------------------------------------------------------------------------}

{$mode objfpc}{$H+}{$J-}
{$modeswitch advancedrecords}

interface

uses
  SysUtils, Math, MathBase.SharedTypes, MathBase.Complex;

type
  EVectorError = class(Exception);
  TRealVector = TDoubleArray;
  TComplexVector = TComplexArray;

  { A read-only selection retaining the source allocation. Writes through
    other aliases are visible. Output buffers must be independent. }
  TRealVectorView = record
  private
    FData: TRealVector;
    FFirst, FCount, FStride: SizeInt;
    procedure PrepareOutput(var Destination: TRealVector);
    function FiniteSample(Index: SizeInt): Double; inline;
  public
    class function Slice(const Data: TRealVector; First, Count, Stride: SizeInt): TRealVectorView; static;
    class function Channel(const Data: TRealVector; ChannelIndex, ChannelCount: SizeInt): TRealVectorView; static;
    function Count: SizeInt;
    function At(Index: SizeInt): Double;
    procedure CopyInto(var Destination: TRealVector);
    function ToVector: TRealVector;
    function Sum: Double;
    function Mean: Double;
    function Norm2: Double;
    procedure ScaleInto(const Factor: Double; var Destination: TRealVector);
  end;

  TVectorKit = class
  public
    class function Add(const A, B: TRealVector): TRealVector; static;
    class procedure AddInto(const A, B: TRealVector; var Destination: TRealVector); static;
    class function Subtract(const A, B: TRealVector): TRealVector; static;
    class procedure SubtractInto(const A, B: TRealVector; var Destination: TRealVector); static;
    class function ElementWiseMultiply(const A, B: TRealVector): TRealVector; static;
    class procedure ElementWiseMultiplyInto(const A, B: TRealVector; var Destination: TRealVector); static;
    class function ElementWiseDivide(const A, B: TRealVector): TRealVector; static;
    class procedure ElementWiseDivideInto(const A, B: TRealVector; var Destination: TRealVector); static;
    class function Scale(const A: TRealVector; const Scalar: Double): TRealVector; static;
    class procedure ScaleInto(const A: TRealVector; const Scalar: Double; var Destination: TRealVector); static;
    class function Axpy(const Alpha: Double; const X, Y: TRealVector): TRealVector; static;
    class procedure AxpyInto(const Alpha: Double; const X, Y: TRealVector; var Destination: TRealVector); static;
    { Elementwise real transforms. Validate before writing, including in-place.
      Sin takes radians in [-65536, 65536]. Ln requires positive values. }
    class function Sin(const X: TRealVector): TRealVector; static;
    class procedure SinInto(const X: TRealVector; var Destination: TRealVector); static;
    class function Exp(const X: TRealVector): TRealVector; static;
    class procedure ExpInto(const X: TRealVector; var Destination: TRealVector); static;
    class function Ln(const X: TRealVector): TRealVector; static;
    class procedure LnInto(const X: TRealVector; var Destination: TRealVector); static;
    class function Sqrt(const X: TRealVector): TRealVector; static;
    class procedure SqrtInto(const X: TRealVector; var Destination: TRealVector); static;
    class function Dot(const A, B: TRealVector): Double; static;
    class function Sum(const A: TRealVector): Double; static;
    class function Mean(const A: TRealVector): Double; static;
    class function Min(const A: TRealVector): Double; static;
    class function Max(const A: TRealVector): Double; static;
    class function Norm2(const A: TRealVector): Double; static;
    class function Normalize(const A: TRealVector): TRealVector; static;
    class procedure NormalizeInto(const A: TRealVector; var Destination: TRealVector); static;

    class function Add(const A, B: TComplexVector): TComplexVector; static;
    class procedure AddInto(const A, B: TComplexVector; var Destination: TComplexVector); static;
    class function Subtract(const A, B: TComplexVector): TComplexVector; static;
    class procedure SubtractInto(const A, B: TComplexVector; var Destination: TComplexVector); static;
    class function Scale(const A: TComplexVector; const Scalar: TComplex): TComplexVector; static;
    class procedure ScaleInto(const A: TComplexVector; const Scalar: TComplex; var Destination: TComplexVector); static;
    class function Axpy(const Alpha: TComplex; const X, Y: TComplexVector): TComplexVector; static;
    class procedure AxpyInto(const Alpha: TComplex; const X, Y: TComplexVector; var Destination: TComplexVector); static;
    class function Dot(const A, B: TComplexVector): TComplex; static;
    class function DotConjugate(const A, B: TComplexVector): TComplex; static;
    class function Norm2(const A: TComplexVector): Double; static;
    class function Normalize(const A: TComplexVector): TComplexVector; static;
    class procedure NormalizeInto(const A: TComplexVector; var Destination: TComplexVector); static;
  end;

implementation

procedure RequireSameLength(const ALength, BLength: Integer; const Operation: string);
begin
  if ALength <> BLength then
    raise EVectorError.CreateFmt('%s: vector lengths must match.', [Operation]);
end;

procedure RequireFiniteRealVector(const A: TRealVector; const Operation: string;
  First: Integer = 0);
var
  I: Integer;
begin
  for I := First to High(A) do
    if IsNan(A[I]) or IsInfinite(A[I]) then
      raise EVectorError.CreateFmt('%s: vector values must be finite.', [Operation]);
end;

procedure RequireFiniteComplexVector(const A: TComplexVector; const Operation: string);
var
  I: Integer;
begin
  for I := 0 to High(A) do
    if not A[I].IsFinite then
      raise EVectorError.CreateFmt('%s: vector values must be finite.', [Operation]);
end;

procedure UpdateScaledSum(const Value: Double; var Scale, SumSquares: Double);
var
  AbsoluteValue, Ratio: Double;
begin
  AbsoluteValue := Abs(Value);
  if AbsoluteValue = 0.0 then
    Exit;
  if Scale < AbsoluteValue then
  begin
    if Scale = 0.0 then
      SumSquares := 1.0
    else
    begin
      Ratio := Scale / AbsoluteValue;
      SumSquares := 1.0 + SumSquares * Sqr(Ratio);
    end;
    Scale := AbsoluteValue;
  end
  else
  begin
    Ratio := AbsoluteValue / Scale;
    SumSquares := SumSquares + Sqr(Ratio);
  end;
end;

procedure PrepareRealDestination(const Source: TRealVector; var Destination: TRealVector);
begin
  if Length(Destination) <> Length(Source) then
    SetLength(Destination, Length(Source));
end;

procedure PrepareComplexDestination(const Source: TComplexVector;
  var Destination: TComplexVector);
begin
  if Length(Destination) <> Length(Source) then
    SetLength(Destination, Length(Source));
end;

procedure AddCompensated(const Value: Double; var Sum, Compensation: Double);
var
  Updated: Double;
begin
  Updated := Sum + Value;
  if Abs(Sum) >= Abs(Value) then
    Compensation := Compensation + ((Sum - Updated) + Value)
  else
    Compensation := Compensation + ((Value - Updated) + Sum);
  Sum := Updated;
end;

function CompensatedTotal(const Sum, Compensation: Double): Double;
begin
  Result := Sum + Compensation;
end;

class function TVectorKit.Add(const A, B: TRealVector): TRealVector;
begin
  Result := nil;
  AddInto(A, B, Result);
end;

class procedure TVectorKit.AddInto(const A, B: TRealVector;
  var Destination: TRealVector);
var
  I: Integer;
begin
  RequireSameLength(Length(A), Length(B), 'AddInto');
  RequireFiniteRealVector(A, 'AddInto');
  RequireFiniteRealVector(B, 'AddInto');
  PrepareRealDestination(A, Destination);
  for I := 0 to High(A) do
    Destination[I] := A[I] + B[I];
end;

class function TVectorKit.Subtract(const A, B: TRealVector): TRealVector;
begin
  Result := nil;
  SubtractInto(A, B, Result);
end;

class procedure TVectorKit.SubtractInto(const A, B: TRealVector;
  var Destination: TRealVector);
var
  I: Integer;
begin
  RequireSameLength(Length(A), Length(B), 'SubtractInto');
  RequireFiniteRealVector(A, 'SubtractInto');
  RequireFiniteRealVector(B, 'SubtractInto');
  PrepareRealDestination(A, Destination);
  for I := 0 to High(A) do
    Destination[I] := A[I] - B[I];
end;

class function TVectorKit.ElementWiseMultiply(const A, B: TRealVector): TRealVector;
begin
  Result := nil;
  ElementWiseMultiplyInto(A, B, Result);
end;

class procedure TVectorKit.ElementWiseMultiplyInto(const A, B: TRealVector;
  var Destination: TRealVector);
var
  I: Integer;
begin
  RequireSameLength(Length(A), Length(B), 'ElementWiseMultiplyInto');
  RequireFiniteRealVector(A, 'ElementWiseMultiplyInto');
  RequireFiniteRealVector(B, 'ElementWiseMultiplyInto');
  PrepareRealDestination(A, Destination);
  for I := 0 to High(A) do
    Destination[I] := A[I] * B[I];
end;

class function TVectorKit.ElementWiseDivide(const A, B: TRealVector): TRealVector;
begin
  Result := nil;
  ElementWiseDivideInto(A, B, Result);
end;

class procedure TVectorKit.ElementWiseDivideInto(const A, B: TRealVector;
  var Destination: TRealVector);
var
  I: Integer;
begin
  RequireSameLength(Length(A), Length(B), 'ElementWiseDivideInto');
  RequireFiniteRealVector(A, 'ElementWiseDivideInto');
  RequireFiniteRealVector(B, 'ElementWiseDivideInto');
  PrepareRealDestination(A, Destination);
  for I := 0 to High(A) do
  begin
    if B[I] = 0.0 then
      raise EVectorError.Create('ElementWiseDivideInto: divisor must be non-zero.');
    Destination[I] := A[I] / B[I];
  end;
end;

class function TVectorKit.Scale(const A: TRealVector; const Scalar: Double): TRealVector;
begin
  Result := nil;
  ScaleInto(A, Scalar, Result);
end;

class procedure TVectorKit.ScaleInto(const A: TRealVector; const Scalar: Double;
  var Destination: TRealVector);
var
  I: Integer;
begin
  RequireFiniteRealVector(A, 'ScaleInto');
  if IsNan(Scalar) or IsInfinite(Scalar) then
    raise EVectorError.Create('ScaleInto: scalar must be finite.');
  PrepareRealDestination(A, Destination);
  for I := 0 to High(A) do
    Destination[I] := A[I] * Scalar;
end;

class function TVectorKit.Axpy(const Alpha: Double; const X, Y: TRealVector): TRealVector;
begin
  Result := nil;
  AxpyInto(Alpha, X, Y, Result);
end;

{$if defined(CPUX86_64) and (defined(LINUX) or defined(WIN64))}
{ The measured binary64 fast path only skips normal numbers and zeros.
  Resume both RTL scans at the first exceptional pair, in X then Y order.
  The skipped prefixes cannot affect the first failure or raise FP flags. }
function NeedsRTLCheck(const X: Double): Boolean; inline;
var
  Raw: QWord absolute X;
  Magnitude: QWord;
begin
  Magnitude := Raw and QWord($7fffffffffffffff);
  Result := (Magnitude >= QWord($7ff0000000000000)) or
    ((Magnitude <> 0) and (Magnitude < QWord($0010000000000000)));
end;

function FirstUncheckedPair(const X, Y: TRealVector): Integer;
var
  I: Integer;
begin
  for I := 0 to High(X) do
    if NeedsRTLCheck(X[I]) or NeedsRTLCheck(Y[I]) then Exit(I);
  Result := Length(X);
end;
{$else}
function FirstUncheckedPair(const X, Y: TRealVector): Integer; inline;
begin
  Result := 0;
end;
{$endif}

class procedure TVectorKit.AxpyInto(const Alpha: Double; const X, Y: TRealVector;
  var Destination: TRealVector);
var
  First, I: Integer;
begin
  RequireSameLength(Length(X), Length(Y), 'AxpyInto');
  First := FirstUncheckedPair(X, Y);
  if First < Length(X) then
  begin
    RequireFiniteRealVector(X, 'AxpyInto', First);
    RequireFiniteRealVector(Y, 'AxpyInto', First);
  end;
  if IsNan(Alpha) or IsInfinite(Alpha) then
    raise EVectorError.Create('AxpyInto: scalar must be finite.');
  PrepareRealDestination(X, Destination);
  for I := 0 to High(X) do
    Destination[I] := Alpha * X[I] + Y[I];
end;

{ For |X| <= 65536, K fits in 15 bits. Split pi after fractional bits
  32, 66 and 101 so each of the first three products fits in binary64.
  Subtract the high parts first, keeping a small remainder near k*pi. }
function ReducedVectorSin(const X: Double): Double;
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

type
  TRealTransform = (vtSin, vtExp, vtLn, vtSqrt);

function NonFiniteInput(const X: Double): Boolean; inline;
{$if (defined(CPUX86_64) and (defined(LINUX) or defined(WIN64))) or defined(WIN32)}
const
  ExponentMask = QWord($7ff0000000000000);
var
  Bits: QWord absolute X;
begin
  Result := (Bits and ExponentMask) = ExponentMask;
end;
{$else}
begin
  Result := IsNan(X) or IsInfinite(X);
end;
{$endif}

class function TRealVectorView.Slice(const Data: TRealVector;
  First, Count, Stride: SizeInt): TRealVectorView;
begin
  if (Stride = 0) or (Count < 0) or (First < 0) or (First > Length(Data)) then
    raise EVectorError.Create('Slice: invalid offset, count or stride.');
  if Count = 0 then Exit(Default(TRealVectorView));
  if First = Length(Data) then
    raise EVectorError.Create('Slice: first sample is outside the vector.');
  { Both distances are nonnegative. Do not negate Low(SizeInt) or form
    a potentially overflowing last index before validating the stride. }
  if Count > 1 then
    if (Stride > (High(Data) - First) div (Count - 1)) or
       (Stride < -(First div (Count - 1))) then
      raise EVectorError.Create('Slice: last sample is outside the vector.');
  Result.FData := Data;
  Result.FFirst := First;
  Result.FCount := Count;
  Result.FStride := Stride;
end;

class function TRealVectorView.Channel(const Data: TRealVector;
  ChannelIndex, ChannelCount: SizeInt): TRealVectorView;
begin
  if (ChannelCount <= 0) or (ChannelIndex < 0) or (ChannelIndex >= ChannelCount) then
    raise EVectorError.Create('Channel: invalid channel index or frame width.');
  if Length(Data) mod ChannelCount <> 0 then
    raise EVectorError.Create('Channel: incomplete frame.');
  if Length(Data) = 0 then Exit(Default(TRealVectorView));
  Result := Slice(Data, ChannelIndex, Length(Data) div ChannelCount, ChannelCount);
end;

function TRealVectorView.Count: SizeInt;
begin
  if FData = nil then Exit(0);
  Result := FCount;
end;

function TRealVectorView.At(Index: SizeInt): Double;
begin
  if (Index < 0) or (Index >= Count) then
    raise EVectorError.Create('At: sample index out of range.');
  Result := FData[FFirst + Index * FStride];
end;

procedure TRealVectorView.PrepareOutput(var Destination: TRealVector);
begin
  if (FData <> nil) and (Pointer(Destination) = Pointer(FData)) then
    raise EVectorError.Create('Vector view: output shares source storage.');
  if Length(Destination) <> Count then SetLength(Destination, Count);
end;

procedure TRealVectorView.CopyInto(var Destination: TRealVector);
var
  I: SizeInt;
begin
  PrepareOutput(Destination);
  for I := 0 to Count - 1 do
    Move(FData[FFirst + I * FStride], Destination[I], SizeOf(Double));
end;

function TRealVectorView.ToVector: TRealVector;
begin
  Result := nil;
  CopyInto(Result);
end;

function TRealVectorView.FiniteSample(Index: SizeInt): Double;
var
  Position: SizeInt;
begin
  Position := FFirst + Index * FStride;
  if NonFiniteInput(FData[Position]) then
    raise EVectorError.Create('Vector view: samples must be finite.');
  Result := FData[Position];
end;

function TRealVectorView.Sum: Double;
var
  I: SizeInt;
  Compensation: Double;
begin
  Result := 0.0;
  Compensation := 0.0;
  for I := 0 to Count - 1 do
    AddCompensated(FiniteSample(I), Result, Compensation);
  Result := CompensatedTotal(Result, Compensation);
end;

function TRealVectorView.Mean: Double;
begin
  if Count = 0 then
    raise EVectorError.Create('Mean: empty vector view.');
  Result := Sum / Count;
end;

function TRealVectorView.Norm2: Double;
var
  I: SizeInt;
  Scale, Squares: Double;
begin
  Scale := 0.0;
  Squares := 0.0;
  for I := 0 to Count - 1 do
    UpdateScaledSum(FiniteSample(I), Scale, Squares);
  Result := Scale * System.Sqrt(Squares);
end;

procedure TRealVectorView.ScaleInto(const Factor: Double; var Destination: TRealVector);
var
  I: SizeInt;
  Gain: Double;
begin
  if NonFiniteInput(Factor) then
    raise EVectorError.Create('ScaleInto: factor must be finite.');
  { The factor can itself be an element of Destination. }
  Gain := Factor;
  for I := 0 to Count - 1 do FiniteSample(I);
  PrepareOutput(Destination);
  for I := 0 to Count - 1 do
    Destination[I] := FData[FFirst + I * FStride] * Gain;
end;

procedure TransformRealVector(Op: TRealTransform; const X: TRealVector;
  var Destination: TRealVector);
const
  { Largest binary64 input below ln(MaxDouble). }
  MaxLog: Double = 709.78271289338397;
var
  I: SizeInt;
begin
  { Unmasked underflow, denormals or inexact arithmetic could otherwise
    trap part way through an in-place call. Never change the caller's FPU. }
  if (Length(X) <> 0) and ((GetRoundMode <> rmNearest) or
    not ([exDenormalized, exUnderflow, exPrecision] <= GetExceptionMask)) then
    raise EVectorError.Create('Vector transforms require round-to-nearest and masked denormal, underflow and precision exceptions.');

  for I := 0 to High(X) do
  begin
    if NonFiniteInput(X[I]) then
      raise EVectorError.Create('Vector transforms require finite values.');
    case Op of
      vtSin:
        if Abs(X[I]) > 65536 then
          raise EVectorError.Create('SinInto: magnitude must not exceed 65536 radians.');
      vtExp:
        if X[I] > MaxLog then
          raise EVectorError.Create('ExpInto: result exceeds Double range.');
      vtLn:
        if X[I] <= 0 then
          raise EVectorError.Create('LnInto: values must be positive.');
      vtSqrt:
        if X[I] < 0 then
          raise EVectorError.Create('SqrtInto: values must be nonnegative.');
    end;
  end;

  PrepareRealDestination(X, Destination);
  case Op of
    vtSin:
      for I := 0 to High(X) do Destination[I] := ReducedVectorSin(X[I]);
    vtExp:
      for I := 0 to High(X) do
        if X[I] < -746.0 then Destination[I] := 0.0
        else Destination[I] := System.Exp(X[I]);
    vtLn:
      for I := 0 to High(X) do Destination[I] := System.Ln(X[I]);
    vtSqrt:
      for I := 0 to High(X) do Destination[I] := System.Sqrt(X[I]);
  end;
end;

class function TVectorKit.Sin(const X: TRealVector): TRealVector;
begin
  Result := nil;
  SinInto(X, Result);
end;

class procedure TVectorKit.SinInto(const X: TRealVector; var Destination: TRealVector);
begin
  TransformRealVector(vtSin, X, Destination);
end;

class function TVectorKit.Exp(const X: TRealVector): TRealVector;
begin
  Result := nil;
  ExpInto(X, Result);
end;

class procedure TVectorKit.ExpInto(const X: TRealVector; var Destination: TRealVector);
begin
  TransformRealVector(vtExp, X, Destination);
end;

class function TVectorKit.Ln(const X: TRealVector): TRealVector;
begin
  Result := nil;
  LnInto(X, Result);
end;

class procedure TVectorKit.LnInto(const X: TRealVector; var Destination: TRealVector);
begin
  TransformRealVector(vtLn, X, Destination);
end;

class function TVectorKit.Sqrt(const X: TRealVector): TRealVector;
begin
  Result := nil;
  SqrtInto(X, Result);
end;

class procedure TVectorKit.SqrtInto(const X: TRealVector; var Destination: TRealVector);
begin
  TransformRealVector(vtSqrt, X, Destination);
end;

class function TVectorKit.Dot(const A, B: TRealVector): Double;
var
  I: Integer;
  Compensation: Double;
begin
  RequireSameLength(Length(A), Length(B), 'Dot');
  RequireFiniteRealVector(A, 'Dot');
  RequireFiniteRealVector(B, 'Dot');
  Result := 0.0;
  Compensation := 0.0;
  for I := 0 to High(A) do
    AddCompensated(A[I] * B[I], Result, Compensation);
  Result := CompensatedTotal(Result, Compensation);
end;

class function TVectorKit.Sum(const A: TRealVector): Double;
var
  I: Integer;
  Compensation: Double;
begin
  RequireFiniteRealVector(A, 'Sum');
  Result := 0.0;
  Compensation := 0.0;
  for I := 0 to High(A) do
    AddCompensated(A[I], Result, Compensation);
  Result := CompensatedTotal(Result, Compensation);
end;

class function TVectorKit.Mean(const A: TRealVector): Double;
begin
  if Length(A) = 0 then
    raise EVectorError.Create('Mean: vector must not be empty.');
  Result := Sum(A) / Length(A);
end;

class function TVectorKit.Min(const A: TRealVector): Double;
var
  I: Integer;
begin
  RequireFiniteRealVector(A, 'Min');
  if Length(A) = 0 then
    raise EVectorError.Create('Min: vector must not be empty.');
  Result := A[0];
  for I := 1 to High(A) do
    if A[I] < Result then Result := A[I];
end;

class function TVectorKit.Max(const A: TRealVector): Double;
var
  I: Integer;
begin
  RequireFiniteRealVector(A, 'Max');
  if Length(A) = 0 then
    raise EVectorError.Create('Max: vector must not be empty.');
  Result := A[0];
  for I := 1 to High(A) do
    if A[I] > Result then Result := A[I];
end;

class function TVectorKit.Norm2(const A: TRealVector): Double;
var
  I: Integer;
  NormScale, SumSquares: Double;
begin
  RequireFiniteRealVector(A, 'Norm2');
  NormScale := 0.0;
  SumSquares := 0.0;
  for I := 0 to High(A) do
    UpdateScaledSum(A[I], NormScale, SumSquares);
  Result := NormScale * System.Sqrt(SumSquares);
end;

class function TVectorKit.Normalize(const A: TRealVector): TRealVector;
begin
  Result := nil;
  NormalizeInto(A, Result);
end;

class procedure TVectorKit.NormalizeInto(const A: TRealVector;
  var Destination: TRealVector);
var
  LengthA: Double;
begin
  LengthA := Norm2(A);
  if LengthA = 0.0 then
    raise EVectorError.Create('NormalizeInto: zero vector has no direction.');
  ScaleInto(A, 1.0 / LengthA, Destination);
end;

class function TVectorKit.Add(const A, B: TComplexVector): TComplexVector;
begin
  Result := nil;
  AddInto(A, B, Result);
end;

class procedure TVectorKit.AddInto(const A, B: TComplexVector;
  var Destination: TComplexVector);
var
  I: Integer;
begin
  RequireSameLength(Length(A), Length(B), 'Complex AddInto');
  RequireFiniteComplexVector(A, 'Complex AddInto');
  RequireFiniteComplexVector(B, 'Complex AddInto');
  PrepareComplexDestination(A, Destination);
  for I := 0 to High(A) do
    Destination[I] := A[I] + B[I];
end;

class function TVectorKit.Subtract(const A, B: TComplexVector): TComplexVector;
begin
  Result := nil;
  SubtractInto(A, B, Result);
end;

class procedure TVectorKit.SubtractInto(const A, B: TComplexVector;
  var Destination: TComplexVector);
var
  I: Integer;
begin
  RequireSameLength(Length(A), Length(B), 'Complex SubtractInto');
  RequireFiniteComplexVector(A, 'Complex SubtractInto');
  RequireFiniteComplexVector(B, 'Complex SubtractInto');
  PrepareComplexDestination(A, Destination);
  for I := 0 to High(A) do
    Destination[I] := A[I] - B[I];
end;

class function TVectorKit.Scale(const A: TComplexVector; const Scalar: TComplex): TComplexVector;
begin
  Result := nil;
  ScaleInto(A, Scalar, Result);
end;

class procedure TVectorKit.ScaleInto(const A: TComplexVector;
  const Scalar: TComplex; var Destination: TComplexVector);
var
  I: Integer;
begin
  RequireFiniteComplexVector(A, 'Complex ScaleInto');
  if not Scalar.IsFinite then
    raise EVectorError.Create('Complex ScaleInto: scalar must be finite.');
  PrepareComplexDestination(A, Destination);
  for I := 0 to High(A) do
    Destination[I] := A[I] * Scalar;
end;

class function TVectorKit.Axpy(const Alpha: TComplex; const X, Y: TComplexVector): TComplexVector;
begin
  Result := nil;
  AxpyInto(Alpha, X, Y, Result);
end;

class procedure TVectorKit.AxpyInto(const Alpha: TComplex; const X,
  Y: TComplexVector; var Destination: TComplexVector);
var
  I: Integer;
begin
  RequireSameLength(Length(X), Length(Y), 'Complex AxpyInto');
  RequireFiniteComplexVector(X, 'Complex AxpyInto');
  RequireFiniteComplexVector(Y, 'Complex AxpyInto');
  if not Alpha.IsFinite then
    raise EVectorError.Create('Complex AxpyInto: scalar must be finite.');
  PrepareComplexDestination(X, Destination);
  for I := 0 to High(X) do
    Destination[I] := Alpha * X[I] + Y[I];
end;

class function TVectorKit.Dot(const A, B: TComplexVector): TComplex;
var
  I: Integer;
  SumRe, SumIm, CompensationRe, CompensationIm: Double;
  Product: TComplex;
begin
  RequireSameLength(Length(A), Length(B), 'Complex Dot');
  RequireFiniteComplexVector(A, 'Complex Dot');
  RequireFiniteComplexVector(B, 'Complex Dot');
  SumRe := 0.0;
  SumIm := 0.0;
  CompensationRe := 0.0;
  CompensationIm := 0.0;
  for I := 0 to High(A) do
  begin
    Product := A[I] * B[I];
    AddCompensated(Product.Re, SumRe, CompensationRe);
    AddCompensated(Product.Im, SumIm, CompensationIm);
  end;
  Result := TComplex.Create(CompensatedTotal(SumRe, CompensationRe),
    CompensatedTotal(SumIm, CompensationIm));
end;

class function TVectorKit.DotConjugate(const A, B: TComplexVector): TComplex;
var
  I: Integer;
  SumRe, SumIm, CompensationRe, CompensationIm: Double;
  Product: TComplex;
begin
  RequireSameLength(Length(A), Length(B), 'Complex DotConjugate');
  RequireFiniteComplexVector(A, 'Complex DotConjugate');
  RequireFiniteComplexVector(B, 'Complex DotConjugate');
  SumRe := 0.0;
  SumIm := 0.0;
  CompensationRe := 0.0;
  CompensationIm := 0.0;
  for I := 0 to High(A) do
  begin
    Product := A[I].Conjugate * B[I];
    AddCompensated(Product.Re, SumRe, CompensationRe);
    AddCompensated(Product.Im, SumIm, CompensationIm);
  end;
  Result := TComplex.Create(CompensatedTotal(SumRe, CompensationRe),
    CompensatedTotal(SumIm, CompensationIm));
end;

class function TVectorKit.Norm2(const A: TComplexVector): Double;
var
  I: Integer;
  NormScale, SumSquares: Double;
begin
  RequireFiniteComplexVector(A, 'Complex Norm2');
  NormScale := 0.0;
  SumSquares := 0.0;
  for I := 0 to High(A) do
  begin
    UpdateScaledSum(A[I].Re, NormScale, SumSquares);
    UpdateScaledSum(A[I].Im, NormScale, SumSquares);
  end;
  Result := NormScale * System.Sqrt(SumSquares);
end;

class function TVectorKit.Normalize(const A: TComplexVector): TComplexVector;
begin
  Result := nil;
  NormalizeInto(A, Result);
end;

class procedure TVectorKit.NormalizeInto(const A: TComplexVector;
  var Destination: TComplexVector);
var
  LengthA: Double;
begin
  LengthA := Norm2(A);
  if LengthA = 0.0 then
    raise EVectorError.Create('Complex NormalizeInto: zero vector has no direction.');
  ScaleInto(A, TComplex.Create(1.0 / LengthA, 0.0), Destination);
end;

end.
