unit TestVectorTransforms;

{$mode objfpc}{$H+}{$J-}

interface

uses
  SysUtils, Math, fpcunit, testregistry, AlgebraLib.Vectors;

type
  TInto = procedure(const X: TRealVector; var Destination: TRealVector);
  TTestVectorTransforms = class(TTestCase)
  private
    procedure Reject(Apply: TInto; const X: TRealVector; var D: TRealVector);
  published
    procedure TestReferenceGrid;
    procedure TestExceptionalPairs;
    procedure TestCalibrationReport;
    procedure TestStorageAndEmpty;
    procedure TestNonFiniteAndDomainErrors;
    procedure TestSignedZeros;
    procedure TestSinReduction;
    procedure TestExpBoundaries;
    procedure TestFloatingPointEnvironment;
    procedure TestAxpyTailAndErrorOrder;
  end;

implementation

procedure TTestVectorTransforms.Reject(Apply: TInto; const X: TRealVector; var D: TRealVector);
var
  Alias, Saved: TRealVector;
begin
  Alias := D;
  Saved := Copy(D);
  try
    Apply(X, D);
    Fail('Expected EVectorError');
  except
    on EVectorError do ;
  end;
  AssertTrue('storage preserved', Pointer(Alias) = Pointer(D));
  AssertEquals('length preserved', Length(Saved), Length(D));
  if Length(D) > 0 then
    AssertTrue('no partial writes', CompareMem(@D[0], @Saved[0], Length(D)*SizeOf(Double)));
end;

procedure TTestVectorTransforms.TestReferenceGrid;
  procedure Check(Apply: TInto; Input, Expected: QWord);
  const
    Magnitude = QWord($7fffffffffffffff);
    MinNormal = QWord($0010000000000000);
  var
    X: TRealVector;
    Y: Double;
    Actual: QWord;
    LabelText: string;
  begin
    SetLength(X, 1);
    Move(Input, X[0], SizeOf(Input));
    Move(Expected, Y, SizeOf(Y));
    Apply(X, X);
    Move(X[0], Actual, SizeOf(Actual));
    LabelText := 'input ' + IntToHex(Input, 16);
    AssertTrue(LabelText, not (IsNan(X[0]) or IsInfinite(X[0])));
    if (Expected and Magnitude) = 0 then
      AssertTrue(LabelText, Actual = Expected)
    else if (Expected and Magnitude) < MinNormal then
      AssertTrue(LabelText, (Actual >= Expected - 1) and (Actual <= Expected + 1))
    else if Abs(Y) < 1e-12 then
      AssertTrue(LabelText, Abs((X[0] - Y) / Y) <= 2e-12)
    else
      AssertTrue(LabelText, Abs(X[0] - Y) <= 2e-12 * Max(1.0, Abs(Y)));
  end;
begin
  {$I VectorTransformFixtures.inc}
end;

procedure TTestVectorTransforms.TestExceptionalPairs;
var
  X, Y, D: TRealVector;
  I: Integer;
begin
  X := TRealVector.Create(1, 2, 3, 4, 5);
  Y := TRealVector.Create(0, 0, 0, 0, 0);
  for I := 0 to High(Y) do
  begin
    PQWord(@Y[I])^ := 1;
    TVectorKit.AxpyInto(1.5, X, Y, D);
    AssertEquals(7.5, D[4], 0);
    Y[4] := Infinity;
    try
      TVectorKit.AxpyInto(1.0, X, Y, D);
      Fail('accepted invalid Y suffix');
    except
      on E: EVectorError do
        AssertEquals('AxpyInto: vector values must be finite.', E.Message);
    end;
    AssertEquals(1.5, D[0], 0);
    Y[I] := 0;
    Y[4] := 0;
  end;
end;

procedure TTestVectorTransforms.TestCalibrationReport;
var
  X, Offset, Report: TRealVector;
begin
  X := TRealVector.Create(1, 2, 4);
  Offset := TRealVector.Create(-0.5, -1, -2);
  TVectorKit.AxpyInto(1.5, X, Offset, X);
  Report := TVectorKit.Ln(X);
  AssertEquals(0.0, Report[0], 0);
  AssertEquals(System.Ln(2.0), Report[1], 1e-15);
  AssertEquals(System.Ln(4.0), Report[2], 1e-15);
  X[2] := 0;
  Reject(@TVectorKit.LnInto, X, Report);
end;

procedure TTestVectorTransforms.TestStorageAndEmpty;
var
  X, Alias, D: TRealVector;
begin
  X := TRealVector.Create(1, 4, 9);
  Alias := X;
  D := TVectorKit.Sqrt(X);
  AssertTrue(Pointer(D) <> Pointer(X));
  TVectorKit.SqrtInto(X, X);
  AssertTrue(Pointer(X) = Pointer(Alias));
  AssertEquals(3.0, Alias[2], 0);
  D := TRealVector.Create(77);
  Alias := D;
  TVectorKit.ExpInto(X, D);
  AssertEquals(3, Length(D));
  AssertEquals(System.Exp(2.0), D[1], 1e-14);
  AssertEquals(77.0, Alias[0], 0);
  Alias := D;
  TVectorKit.SinInto(nil, D);
  AssertEquals(0, Length(D));
  AssertEquals(3, Length(Alias));
  AssertEquals(0, Length(TVectorKit.Ln(nil)));
  AssertEquals(0, Length(TVectorKit.Exp(nil)));
  AssertEquals(0, Length(TVectorKit.Sqrt(nil)));
end;

procedure TTestVectorTransforms.TestNonFiniteAndDomainErrors;
const
  Invalid: array[0..3] of QWord = ($7ff0000000000000, QWord($fff0000000000000),
    $7ff8000000000001, $7ff0000000000001);
var
  X, D: TRealVector;
  Bits: QWord;
begin
  D := TRealVector.Create(99);
  X := TRealVector.Create(1, 4, 9);
  for Bits in Invalid do
  begin
    Move(Bits, X[2], SizeOf(Bits));
    Reject(@TVectorKit.LnInto, X, D);
    Reject(@TVectorKit.ExpInto, X, X);
    Reject(@TVectorKit.SqrtInto, X, D);
    Reject(@TVectorKit.SinInto, X, X);
  end;
  X[2] := -1;
  Reject(@TVectorKit.SqrtInto, X, X);
  Reject(@TVectorKit.LnInto, X, X);
  X[2] := -65537;
  Reject(@TVectorKit.SinInto, X, D);
  X[2] := 65537;
  Reject(@TVectorKit.SinInto, X, X);
end;

procedure TTestVectorTransforms.TestSignedZeros;
var
  X: TRealVector;
begin
  X := TRealVector.Create(0.0, -0.0);
  Reject(@TVectorKit.LnInto, X, X);
  TVectorKit.SinInto(X, X);
  AssertTrue(PQWord(@X[0])^ = 0);
  AssertTrue(PQWord(@X[1])^ = QWord($8000000000000000));
  TVectorKit.SqrtInto(X, X);
  AssertTrue(PQWord(@X[0])^ = 0);
  AssertTrue(PQWord(@X[1])^ = QWord($8000000000000000));
end;

procedure TTestVectorTransforms.TestSinReduction;
var
  D: TRealVector;
begin
  D := TVectorKit.Sin(TRealVector.Create(Pi, -Pi, 65536, -65536));
  { Sine of the rounded binary64 input, not of mathematical pi. }
  AssertEquals(1.2246467991473532e-16, D[0], 2e-28);
  AssertEquals(-D[0], D[1], 0);
  AssertEquals(0.6920654538227232, D[2], 1e-15);
  AssertEquals(-D[2], D[3], 0);
end;

procedure TTestVectorTransforms.TestExpBoundaries;
var
  X, D: TRealVector;
begin
  X := TRealVector.Create(-1000, -744, 0, 709.78271289338397);
  D := TVectorKit.Exp(X);
  AssertEquals(0.0, D[0], 0);
  AssertTrue(PQWord(@D[1])^ = 2);
  AssertEquals(1.0, D[2], 0);
  AssertTrue((D[3] > 1.79e308) and not IsInfinite(D[3]));
  PQWord(@X[3])^ := $40862e42fefa39f0;
  Reject(@TVectorKit.ExpInto, X, X);
end;

procedure TTestVectorTransforms.TestFloatingPointEnvironment;
var
  Mask: TFPUExceptionMask;
  Mode: TFPURoundingMode;
  X: TRealVector;
begin
  X := TRealVector.Create(1, -744);
  Mode := GetRoundMode;
  Mask := GetExceptionMask;
  try
    SetRoundMode(rmDown);
    Reject(@TVectorKit.SinInto, X, X);
    AssertTrue(GetRoundMode = rmDown);
    SetRoundMode(Mode);
    ClearExceptions(False);
    SetExceptionMask(Mask - [exUnderflow]);
    Reject(@TVectorKit.ExpInto, X, X);
    AssertTrue(GetExceptionMask = Mask - [exUnderflow]);
  finally
    ClearExceptions(False);
    SetExceptionMask(Mask);
    SetRoundMode(Mode);
  end;
end;

procedure TTestVectorTransforms.TestAxpyTailAndErrorOrder;
var
  X, Y, D: TRealVector;
begin
  X := TRealVector.Create(1, 2, 3, 4, 5);
  Y := TRealVector.Create(3, 2, 1, 0, 0);
  PQWord(@Y[4])^ := 1;
  TVectorKit.AxpyInto(1.5, X, Y, D);
  AssertEquals(7.5, D[4], 0);
  X[4] := Infinity;
  PQWord(@Y[1])^ := 1;
  try
    TVectorKit.AxpyInto(NaN, X, Y, D);
    Fail('accepted invalid vector');
  except
    on E: EVectorError do
      AssertEquals('AxpyInto: vector values must be finite.', E.Message);
  end;
  AssertEquals(4.5, D[0], 0);
  AssertEquals(7.5, D[4], 0);
end;

initialization
  RegisterTest(TTestVectorTransforms);
end.
