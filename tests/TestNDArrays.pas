unit TestNDArrays;

{$mode objfpc}{$H+}{$J-}

interface

uses
  fpcunit, testregistry, MathBase.SharedTypes,
  AlgebraLib.DenseMatrices, AlgebraLib.NDArrays;

type
  TTestNDArrays = class(TTestCase)
  published
    procedure TestOwnershipAndOrder;
    procedure TestReshape;
    procedure TestSlice;
    procedure TestDenseBridge;
    procedure TestChannelAndTrial;
    procedure TestTwoSided;
    procedure TestScalars;
    procedure TestEmptyAxes;
    procedure TestInvalidShapeAndIndex;
    procedure TestInvalidSlices;
    procedure TestIncompatibleShapes;
  end;

implementation

procedure CheckShape(const A: TDoubleNDArray; const Expected: array of SizeInt);
var
  D: TSizeIntArray;
  I: SizeInt;
begin
  D := A.Shape;
  TAssert.AssertTrue(A.Rank = Length(Expected));
  TAssert.AssertTrue(Length(D) = Length(Expected));
  for I := 0 to High(D) do
    TAssert.AssertTrue(D[I] = Expected[I]);
end;

procedure CheckValues(const A: TDoubleNDArray; const Expected: array of Double);
var
  V: TDoubleArray;
  I: SizeInt;
begin
  V := A.ToArray;
  TAssert.AssertTrue(A.ElementCount = Length(Expected));
  TAssert.AssertTrue(Length(V) = Length(Expected));
  for I := 0 to High(V) do
    TAssert.AssertEquals(Expected[I], V[I], 0);
end;

procedure TTestNDArrays.TestOwnershipAndOrder;
var
  D: TSizeIntArray;
  V: TDoubleArray;
  A, B: TDoubleNDArray;
begin
  D := TSizeIntArray.Create(2, 1, 3);
  V := TDoubleArray.Create(1,2,3,4,5,6);
  A := TDoubleNDArray.FromValues(D, V);
  D[0] := 0;
  V[0] := 99;
  B := A;
  A := A.Add(B);
  D := B.Shape;
  V := B.ToArray;
  D[2] := 1;
  V[5] := 0;
  CheckShape(B, [2,1,3]);
  CheckValues(B, [1,2,3,4,5,6]);
  AssertEquals(5, B.ValueAt([1,0,1]), 0);
  CheckValues(A, [2,4,6,8,10,12]);
end;

procedure TTestNDArrays.TestReshape;
var
  A, B: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([2,3], [1,2,3,4,5,6]);
  B := A.Reshape([3,2]);
  A := A.Reshape([1,2,3,1]);
  AssertEquals(4, B.ValueAt([1,1]), 0);
  AssertEquals(4, A.ValueAt([0,1,0,0]), 0);
  CheckValues(B, [1,2,3,4,5,6]);
end;

procedure TTestNDArrays.TestSlice;
var
  A, B: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([2,3,2], [1,2,3,4,5,6,7,8,9,10,11,12]);
  B := A.Slice(1, 0, 2, 2);
  CheckShape(B, [2,2,2]);
  CheckValues(B, [1,2,5,6,7,8,11,12]);
  CheckValues(B.Slice(2, 1, 1, High(SizeInt)), [2,6,8,12]);
  A := A.Slice(0, 1, 1);
  CheckValues(A, [7,8,9,10,11,12]);
  CheckValues(B.Slice(1, 1, 1), [5,6,11,12]);
end;

procedure TTestNDArrays.TestDenseBridge;
var
  M, N: IDenseDoubleMatrix;
  A: TDoubleNDArray;
begin
  M := TDenseDoubleMatrix.FromValues(2, 3, [1,2,3,4,5,6]);
  A := TDoubleNDArray.FromMatrix(M.View(0, 1, 2, 2));
  M[1,2] := 7;
  CheckValues(A, [2,3,5,6]);
  N := A.ToMatrix;
  AssertEquals(5, N[1,0], 0);
  N[1,0] := 99;
  AssertEquals(5, A.ValueAt([1,0]), 0);
  CheckValues(TDoubleNDArray.FromMatrix(M.ColumnView(2)), [3,7]);
  CheckShape(TDoubleNDArray.FromMatrix(TDenseDoubleMatrix.Zeros(0,3)), [0,3]);
end;

procedure TTestNDArrays.TestChannelAndTrial;
var
  A, B, C: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([2,2,3], [11,22,33,14,25,36,17,28,39,20,31,42]);
  B := TDoubleNDArray.FromValues([3], [10,20,30]);
  C := TDoubleNDArray.FromValues([2,1,1], [2,0.5]);
  A := A.Subtract(B).MultiplyElements(C);
  CheckShape(A, [2,2,3]);
  CheckValues(A, [2,4,6,8,10,12,3.5,4,4.5,5,5.5,6]);
end;

procedure TTestNDArrays.TestTwoSided;
var
  A, B: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([2,1,2], [1,2,3,4]);
  B := TDoubleNDArray.FromValues([3,1], [10,20,30]);
  CheckShape(B.Subtract(A), [2,3,2]);
  CheckValues(B.Subtract(A), [9,8,19,18,29,28,7,6,17,16,27,26]);
  CheckValues(A.Add(B), [11,12,21,22,31,32,13,14,23,24,33,34]);
  CheckValues(B.MultiplyElements(A), [10,20,20,40,30,60,30,40,60,80,90,120]);
end;

procedure TTestNDArrays.TestScalars;
var
  A, B: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([], [5]);
  B := TDoubleNDArray.FromValues([2], [1,2]);
  CheckShape(A.Add(A), []);
  AssertEquals(25, A.MultiplyElements(A).ValueAt([]), 0);
  CheckValues(A.Subtract(B), [4,3]);
  CheckValues(B.Subtract(A), [-4,-3]);
  CheckValues(A.Reshape([1,1]), [5]);
end;

procedure TTestNDArrays.TestEmptyAxes;
var
  A, B: TDoubleNDArray;
  M: IDenseDoubleMatrix;
begin
  A := TDoubleNDArray.FromValues([0,1], []);
  B := TDoubleNDArray.FromValues([1,3], [1,2,3]);
  CheckShape(A.Add(B), [0,3]);
  CheckValues(B.Add(A), []);
  M := B.Subtract(A).ToMatrix;
  AssertTrue((M.Rows = 0) and (M.Cols = 3));
  CheckShape(B.Slice(1,3,0), [1,0]);
  A := A.Reshape([High(SizeInt), High(SizeInt), 0]);
  CheckShape(A.Slice(0, 1, 1), [1, High(SizeInt), 0]);
end;

procedure TTestNDArrays.TestInvalidShapeAndIndex;
var
  A, Invalid: TDoubleNDArray;
  I: Integer;
begin
  Invalid := Default(TDoubleNDArray);
  A := TDoubleNDArray.FromValues([2], [4,5]);
  for I := 0 to 11 do
  begin
    try
      case I of
        0: Invalid.Rank;
        1: A.Add(Invalid);
        2: TDoubleNDArray.FromValues([0,-1], []);
        3: TDoubleNDArray.FromValues([High(SizeInt),2], []);
        4: TDoubleNDArray.FromValues([], []);
        5: A.Reshape([3]);
        6: A.ValueAt([]);
        7: A.ValueAt([-1]);
        8: A.ValueAt([2]);
        9: A.ToMatrix;
        10: TDoubleNDArray.FromMatrix(nil);
        11: A.Slice(0,0,0).ValueAt([0]);
      end;
      Fail('Accepted invalid array input');
    except
      on ENDArrayError do Continue;
    end;
  end;
end;

procedure TTestNDArrays.TestInvalidSlices;
var
  A: TDoubleNDArray;
  I: Integer;
begin
  A := TDoubleNDArray.FromValues([3], [1,2,3]);
  for I := 0 to 8 do
  begin
    try
      case I of
        0: A.Slice(-1,0,1);
        1: A.Slice(1,0,1);
        2: A.Slice(0,-1,1);
        3: A.Slice(0,4,0);
        4: A.Slice(0,3,1);
        5: A.Slice(0,0,-1);
        6: A.Slice(0,0,1,0);
        7: A.Slice(0,0,2,High(SizeInt));
        8: A.Slice(0,1,High(SizeInt),2);
      end;
      Fail('Accepted invalid slice');
    except
      on ENDArrayError do Continue;
    end;
  end;
end;

procedure TTestNDArrays.TestIncompatibleShapes;
var
  A, B: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([2,1], [1,2]);
  B := TDoubleNDArray.FromValues([3,1], [1,2,3]);
  try
    A.Add(B);
    Fail('Accepted incompatible axes');
  except
    on ENDArrayError do ;
  end;
  try
    A.Add(B.Slice(0,0,0));
    Fail('Accepted incompatible empty axis');
  except
    on ENDArrayError do ;
  end;
end;

initialization
  RegisterTest(TTestNDArrays);

end.
