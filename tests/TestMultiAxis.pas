unit TestMultiAxis;

{$mode objfpc}{$H+}{$J-}

interface

uses
  Math, fpcunit, testregistry, MathBase.SharedTypes, AlgebraLib.DenseMatrices,
  AlgebraLib.NDArrays;

type
  TTestMultiAxis = class(TTestCase)
  published
    procedure TestChannels;
    procedure TestDivisors;
    procedure TestRetainedOrder;
    procedure TestIrregularBlocks;
    procedure TestAdjacent;
    procedure TestCompatibility;
    procedure TestCompensation;
    procedure TestRange;
    procedure TestEmpty;
    procedure TestInvalid;
    procedure TestNonfinite;
    procedure TestOwnership;
  end;

implementation

procedure CheckValues(const A: TDoubleNDArray; const Shape: array of SizeInt;
  const Expected: array of Double);
var
  D: TSizeIntArray;
  V: TDoubleArray;
  I: SizeInt;
begin
  D := A.Shape;
  V := A.ToArray;
  TAssert.AssertTrue('rank', Length(D) = Length(Shape));
  for I := 0 to High(D) do TAssert.AssertTrue('shape', D[I] = Shape[I]);
  TAssert.AssertTrue('count', Length(V) = Length(Expected));
  for I := 0 to High(V) do TAssert.AssertTrue('value', V[I] = Expected[I]);
end;

function Recording: TDoubleNDArray;
begin
  Result := TDoubleNDArray.FromValues([2,3,2],
    [2,8, 2,5, 1.5,3, 14,20, 8,11, 4.5,6]);
end;

procedure TTestMultiAxis.TestChannels;
var
  A, M: TDoubleNDArray;
begin
  A := Recording;
  CheckValues(A.Sum([0,2]), [3], [44,26,15]);
  M := A.Mean([2,0], True);
  CheckValues(M, [1,3,1], [11,6.5,3.75]);
  CheckValues(A.Subtract(M), [2,3,2],
    [-9,-3, -4.5,-1.5, -2.25,-0.75, 3,9, 1.5,4.5, 0.75,2.25]);
end;

procedure TTestMultiAxis.TestDivisors;
var
  A: TDoubleNDArray;
begin
  A := Recording;
  CheckValues(A.PopulationVariance(2).Mean(0), [3], [9,2.25,0.5625]);
  CheckValues(A.PopulationVariance([0,2]), [3], [45,11.25,2.8125]);
  CheckValues(A.SampleVariance([2,0], True), [1,3,1], [60,15,3.75]);
  AssertEquals(Sqrt(45.0), A.PopulationStandardDeviation([2,0]).ValueAt([0]), 1e-14);
  AssertEquals(Sqrt(60.0), A.SampleStandardDeviation([0,2]).ValueAt([0]), 1e-14);
end;

procedure TTestMultiAxis.TestRetainedOrder;
var
  A: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([2,2,3,2],
    [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23]);
  CheckValues(A.Mean([3,0]), [2,3], [6.5,8.5,10.5,12.5,14.5,16.5]);
  CheckValues(A.Mean([0,3], True), [1,2,3,1], [6.5,8.5,10.5,12.5,14.5,16.5]);
end;

procedure TTestMultiAxis.TestIrregularBlocks;
var
  A: TDoubleNDArray;
  V: TDoubleArray;
  I: SizeInt;
begin
  SetLength(V, 64);
  for I := 0 to High(V) do V[I] := I;
  A := TDoubleNDArray.FromValues([2,2,2,2,2,2], V);
  CheckValues(A.Sum([4,0,2]), [2,2,2], [168,176,200,208,296,304,328,336]);
  CheckValues(A.Mean([2,4,0]), [2,2,2], [21,22,25,26,37,38,41,42]);
end;

procedure TTestMultiAxis.TestAdjacent;
var
  A: TDoubleNDArray;
begin
  A := Recording;
  CheckValues(A.Sum([1,0]), [2], [32,53]);
  CheckValues(A.Sum([1,2]), [2], [21.5,63.5]);
  CheckValues(A.Sum([2,0,1]), [], [85]);
  CheckValues(A.Sum([0,1,2], True), [1,1,1], [85]);
  A := TDoubleNDArray.FromValues([1,2,1], [7,9]);
  CheckValues(A.PopulationVariance([0,2]), [2], [0,0]);
  try
    A.SampleVariance([0,2]);
    Fail('Accepted singleton sample');
  except on ENDArrayError do Exit; end;
end;

procedure TTestMultiAxis.TestCompatibility;
type
  TAxisMethod = function(Axis: SizeInt; KeepDims: Boolean): TDoubleNDArray of object;
var
  A: TDoubleNDArray;
  F: TAxisMethod;
  M: TMethod;
begin
  A := Recording;
  F := @A.Mean;
  M := TMethod(@A.Mean);
  AssertTrue(M.Code = TMethod(F).Code);
  CheckValues(F(1, False), [2,2], A.Mean([1]).ToArray);
  CheckValues(A.Mean(1), [2,2], A.Mean([1]).ToArray);
  CheckValues(A.SampleVariance([2], True), [2,3,1], A.SampleVariance(2).ToArray);
end;

procedure TTestMultiAxis.TestCompensation;
var
  A: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([2,1,2], [1e16,1,-1e16,0]);
  CheckValues(A.Sum([2,0]), [1], [1]);
  CheckValues(A.Mean([0,2]), [1], [0.25]);
  A := TDoubleNDArray.FromValues([2,1,1], [1e16,10000000000000002.0]);
  CheckValues(A.PopulationVariance([0,2]), [1], [1]);
end;

procedure TTestMultiAxis.TestRange;
var
  A: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([2,1,1], [1.5e308,1.5e308]);
  CheckValues(A.Mean([0,2]), [1], [1.5e308]);
  try
    A.Sum([0,2]);
    Fail('Accepted overflowing sum');
  except on ENDArrayError do ; end;
  A := TDoubleNDArray.FromValues([2,1,1], [-1e200,1e200]);
  CheckValues(A.PopulationStandardDeviation([2,0]), [1], [1e200]);
  try
    A.PopulationVariance([2,0]);
    Fail('Accepted overflowing variance');
  except on ENDArrayError do ; end;
  A := TDoubleNDArray.FromValues([2,1,1], [-1e-200,1e-200]);
  CheckValues(A.PopulationStandardDeviation([0,2]), [1], [1e-200]);
end;

procedure TTestMultiAxis.TestEmpty;
var
  A: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([2,0,3], []);
  CheckValues(A.SampleVariance([0,2]), [0], []);
  CheckValues(A.Mean([0,2], True), [1,0,1], []);
  CheckValues(A.Sum([0,1]), [3], [0,0,0]);
  try
    A.Mean([1,0]);
    Fail('Accepted empty mean');
  except on ENDArrayError do ; end;
  A := TDoubleNDArray.FromValues([High(SizeInt),0,High(SizeInt),2], []);
  CheckValues(A.Sum([0,2]), [0,2], []);
  try
    A.Sum([1,3]);
    Fail('Accepted oversized output');
  except on ENDArrayError do Exit; end;
end;

procedure TTestMultiAxis.TestInvalid;
var
  A: TDoubleNDArray;
  procedure Reject(const Axes: array of SizeInt);
  begin
    try
      A.Sum(Axes);
      Fail('Accepted invalid axes');
    except on ENDArrayError do Exit; end;
  end;
begin
  A := Default(TDoubleNDArray);
  Reject([0,1]);
  A := TDoubleNDArray.FromValues([], [1]);
  Reject([]);
  A := Recording;
  Reject([]);
  Reject([-1,2]);
  Reject([1,3]);
  A := TDoubleNDArray.FromValues([2,0,3], []);
  Reject([0,0]);
  Reject([1,2,2,0]);
end;

procedure TTestMultiAxis.TestNonfinite;
var
  A: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([2,1,2], [0,0,0,NaN]);
  try
    A.Mean([0,2]);
    Fail('Accepted NaN');
  except on ENDArrayError do ; end;
  A := TDoubleNDArray.FromValues([2,1,2], [0,0,0,Infinity]);
  try
    A.SampleVariance([0,2]);
    Fail('Accepted infinity');
  except on ENDArrayError do Exit; end;
end;

procedure TTestMultiAxis.TestOwnership;
var
  A, B, C: TDoubleNDArray;
  V: TDoubleArray;
  D: TSizeIntArray;
begin
  A := Recording;
  B := A;
  A := A.Mean([0,2]);
  C := A;
  V := A.ToArray;
  D := A.Shape;
  V[0] := 100;
  D[0] := 7;
  CheckValues(C, [3], [11,6.5,3.75]);
  CheckValues(B.Sum([0,2]), [3], [44,26,15]);
end;

initialization
  RegisterTest(TTestMultiAxis);
end.
