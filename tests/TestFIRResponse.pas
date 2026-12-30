unit TestFIRResponse;

{$mode objfpc}{$H+}{$J-}

interface

uses
  Math, fpcunit, testregistry, MathBase.SharedTypes, MathBase.Complex,
  EngineeringLib.Signal, EngineeringLib.DSP;

type
  TTestFIRResponse = class(TTestCase)
  published
    procedure TestClosedForm;
    procedure TestHzAndDelay;
    procedure TestWindowShapes;
    procedure TestDirectResponse;
    procedure TestEndpointsAndOrder;
    procedure TestSubnormalNyquist;
    procedure TestStreamingTail;
    procedure TestInvalidDesign;
    procedure TestInvalidResponse;
  end;

implementation

procedure TTestFIRResponse.TestClosedForm;
var
  D: TFIRLowPassDesign;
begin
  { At Fs/4, the rectangular 3-tap kernel is [1/pi, 1/2, 1/pi]. }
  D := TDSPKit.DesignFIRLowPassHz(3, 8000, 2000, wtRectangular);
  AssertEquals(3, Length(D.Coefficients));
  AssertEquals(1, D.DelaySamples);
  AssertEquals(2 / (4 + Pi), D.Coefficients[0], 1E-14);
  AssertEquals(Pi / (4 + Pi), D.Coefficients[1], 1E-14);
  AssertEquals(D.Coefficients[0], D.Coefficients[2], 1E-14);
end;

procedure TTestFIRResponse.TestHzAndDelay;
var
  D: TFIRLowPassDesign;
  Ref: TDoubleArray;
  H: TComplexArray;
  I: SizeInt;
begin
  D := TDSPKit.DesignFIRLowPassHz(65, 48000, 4800);
  AssertEquals(65, Length(D.Coefficients));
  AssertEquals(32, D.DelaySamples);
  Ref := TSignalKit.DesignFIRLowPass(0.1, 64, wtHamming);
  for I := 0 to High(Ref) do
    AssertEquals('cycles per sample', Ref[I], D.Coefficients[I], 1E-14);
  H := TDSPKit.EvaluateFIRResponse(D.Coefficients, 48000,
    TDoubleArray.Create(2400, 9600));
  AssertEquals(0.99989675, H[0].Magnitude, 5E-9);
  AssertEquals(0.00002029, H[1].Magnitude, 5E-9);
  D := TDSPKit.DesignFIRLowPassHz(16385, 512, 0.4375);
  AssertEquals(16385, Length(D.Coefficients));
  AssertEquals(8192, D.DelaySamples);
  H := TDSPKit.EvaluateFIRResponse(D.Coefficients, 512, TDoubleArray.Create(0));
  AssertEquals(1.0, H[0].Re, 1E-12);
end;

procedure TTestFIRResponse.TestWindowShapes;
var
  W: TWindowType;
  D: TFIRLowPassDesign;
  S: Double;
  I: SizeInt;
begin
  for W := Low(TWindowType) to High(TWindowType) do
  begin
    D := TDSPKit.DesignFIRLowPassHz(33, 44100, 3700, W);
    S := 0;
    for I := 0 to 32 do
    begin
      S := S + D.Coefficients[I];
      AssertEquals('symmetry', D.Coefficients[I], D.Coefficients[32-I], 1E-12);
    end;
    AssertEquals('unit DC', 1.0, S, 1E-12);
    S := D.Coefficients[16];
    D.Coefficients[16] := -123;
    D := TDSPKit.DesignFIRLowPassHz(33, 44100, 3700, W);
    AssertEquals('fresh taps', S, D.Coefficients[16], 0);
  end;
end;

procedure TTestFIRResponse.TestDirectResponse;
var
  C, F: TDoubleArray;
  H: TComplexArray;
  I, J: Integer;
  R, Q, A: Double;
begin
  C := TDoubleArray.Create(1, -0.3, 0, 0.15, -0.02, 0.085);
  F := TDoubleArray.Create(2351.75, 7000, 0, 1200, 7999.9, 8000);
  H := TDSPKit.EvaluateFIRResponse(C, 16000, F);
  AssertEquals(Length(F), Length(H));
  for I := 0 to High(F) do
  begin
    R := 0;
    Q := 0;
    for J := 0 to High(C) do
    begin
      A := 2 * Pi * J * F[I] / 16000;
      R := R + C[J] * Cos(A);
      Q := Q - C[J] * Sin(A);
    end;
    AssertEquals('real response', R, H[I].Re, 1E-12);
    AssertEquals('imaginary response', Q, H[I].Im, 1E-12);
  end;
  AssertEquals(2351.75, F[0], 0);
  AssertEquals(1.0, C[0], 0);
end;

procedure TTestFIRResponse.TestEndpointsAndOrder;
var
  H: TComplexArray;
begin
  H := TDSPKit.EvaluateFIRResponse(TDoubleArray.Create(0, 1), 8,
    TDoubleArray.Create(4, 2, 0, 2));
  AssertEquals(-1.0, H[0].Re, 0);
  AssertEquals(0.0, H[0].Im, 0);
  AssertEquals(0.0, H[1].Re, 1E-14);
  AssertEquals(-1.0, H[1].Im, 1E-14);
  AssertEquals(1.0, H[2].Re, 0);
  AssertEquals(0.0, H[2].Im, 0);
  AssertEquals(H[1].Im, H[3].Im, 0);
  H := TDSPKit.EvaluateFIRResponse(TDoubleArray.Create(-2), 8, TDoubleArray.Create(1));
  AssertEquals(-2.0, H[0].Re, 0);
  AssertEquals(0.0, H[0].Im, 0);
end;

procedure TTestFIRResponse.TestSubnormalNyquist;
var
  Bits: QWord;
  UnitHz: Double;
  H: TComplexArray;
begin
  { The smallest positive binary64 value. Fs/2 rounds up for Fs=3
    units and down for Fs=5 units if stored as a Double. }
  Bits := 1;
  Move(Bits, UnitHz, SizeOf(UnitHz));
  try
    TDSPKit.EvaluateFIRResponse(TDoubleArray.Create(0, 1), 3 * UnitHz,
      TDoubleArray.Create(2 * UnitHz));
    Fail('accepted frequency above exact Nyquist');
  except on EDSPError do ; end;
  H := TDSPKit.EvaluateFIRResponse(TDoubleArray.Create(0, 1), 5 * UnitHz,
    TDoubleArray.Create(2 * UnitHz));
  AssertEquals('below exact Nyquist', Cos(4 * Pi / 5), H[0].Re, 1E-12);
  AssertEquals('below exact Nyquist', -Sin(4 * Pi / 5), H[0].Im, 1E-12);
end;

procedure TTestFIRResponse.TestStreamingTail;
var
  D: TFIRLowPassDesign;
  Stream: TStreamingFIR;
  X, Y, Block, Tail: TDoubleArray;
  Split, I: Integer;
begin
  D := TDSPKit.DesignFIRLowPassHz(9, 8000, 1300);
  X := TDoubleArray.Create(1, -1, 2, 0, 0, 5, -3, 1, 0, 0.5, -0.75);
  SetLength(Tail, 8);
  Y := TSignalKit.ApplyFIRFilter(X, D.Coefficients);
  Stream := TStreamingFIR.Create(D.Coefficients);
  D.Coefficients[0] := 100;
  for Split := 0 to Length(X) do
  begin
    Stream.Reset;
    Block := Stream.ProcessBlock(Copy(X, 0, Split));
    for I := 0 to High(Block) do AssertEquals(Y[I], Block[I], 1E-12);
    Block := Stream.ProcessBlock(Copy(X, Split, Length(X) - Split));
    for I := 0 to High(Block) do AssertEquals(Y[Split + I], Block[I], 1E-12);
    Block := Stream.ProcessBlock(Tail);
    AssertEquals(Length(Y), Length(X) + Length(Block));
    for I := 0 to High(Block) do AssertEquals(Y[Length(X) + I], Block[I], 1E-12);
  end;
end;

procedure TTestFIRResponse.TestInvalidDesign;
  procedure Reject(N: SizeInt; Rate, Cutoff: Double);
  begin
    try
      TDSPKit.DesignFIRLowPassHz(N, Rate, Cutoff);
      Fail('accepted invalid design');
    except on EDSPError do Exit; end;
  end;
begin
  Reject(-1, 8, 2);
  Reject(1, 8, 2);
  Reject(4, 8, 2);
  Reject(16387, 8, 2);
  Reject(High(SizeInt), 8, 2);
  Reject(5, 0, 1);
  Reject(5, NaN, 1);
  Reject(5, Infinity, 1);
  Reject(5, 8, NaN);
  Reject(5, 8, Infinity);
  Reject(5, 8, 0);
  Reject(5, 8, -1);
  Reject(5, 8, 4);
  Reject(5, 8, 5);
  Reject(5, 1E300, 0.01);
end;

procedure TTestFIRResponse.TestInvalidResponse;
  procedure Reject(const C: TDoubleArray; Rate: Double; const F: TDoubleArray);
  begin
    try
      TDSPKit.EvaluateFIRResponse(C, Rate, F);
      Fail('accepted invalid response');
    except on EDSPError do Exit; end;
  end;
var
  V: TDoubleArray;
begin
  V := TDoubleArray.Create(1);
  Reject(nil, 8, V);
  Reject(V, 8, nil);
  Reject(V, -8, V);
  Reject(V, Infinity, V);
  Reject(V, NaN, V);
  Reject(TDoubleArray.Create(1, Infinity), 8, V);
  Reject(TDoubleArray.Create(NaN), 8, V);
  Reject(V, 8, TDoubleArray.Create(2, 5));
  Reject(V, 8, TDoubleArray.Create(-1));
  Reject(V, 8, TDoubleArray.Create(NaN));
  Reject(V, 8, TDoubleArray.Create(Infinity));
  Reject(TDoubleArray.Create(MaxDouble, MaxDouble), 8, TDoubleArray.Create(0));
end;

initialization
  RegisterTest(TTestFIRResponse);
end.
