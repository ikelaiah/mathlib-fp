unit TestAxisPermutation;

{$mode objfpc}{$H+}{$J-}

interface

uses
  fpcunit, testregistry, MathBase.SharedTypes, AlgebraLib.DenseMatrices,
  AlgebraLib.NDArrays;

type
  TTestAxisPermutation = class(TTestCase)
  published
    procedure TestCycle;
    procedure TestBlocks;
    procedure TestScalarAndSingletons;
    procedure TestEmpty;
    procedure TestInvalid;
    procedure TestOwnership;
    procedure TestBits;
    procedure TestTrial;
  end;

implementation

procedure CheckPermutation(const A: TDoubleNDArray; const D: array of SizeInt;
  const V: array of Double);
var
  Shape: TSizeIntArray;
  Values: TDoubleArray;
  I: SizeInt;
begin
  Shape := A.Shape;
  Values := A.ToArray;
  TAssert.AssertTrue(Length(Shape) = Length(D));
  TAssert.AssertTrue(Length(Values) = Length(V));
  for I := 0 to High(D) do TAssert.AssertTrue(Shape[I] = D[I]);
  for I := 0 to High(V) do TAssert.AssertTrue(Values[I] = V[I]);
end;

procedure TTestAxisPermutation.TestCycle;
var
  A, B: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([2,2,2], [0,1,2,3,4,5,6,7]);
  B := A.PermuteAxes([2,0,1]);
  CheckPermutation(B, [2,2,2], [0,2,4,6,1,3,5,7]);
  CheckPermutation(B.PermuteAxes([1,2,0]), A.Shape, A.ToArray);
  A := A.Reshape([1,2,4]);
  CheckPermutation(A.PermuteAxes([2,0,1]), [4,1,2], [0,4,1,5,2,6,3,7]);
end;

procedure TTestAxisPermutation.TestBlocks;
var
  A, B: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([2,2,3], [0,1,2,3,4,5,6,7,8,9,10,11]);
  B := A.PermuteAxes([1,0,2]);
  CheckPermutation(B, [2,2,3], [0,1,2,6,7,8,3,4,5,9,10,11]);
  CheckPermutation(B.Slice(0,0,1).Reshape([2,3]).PermuteAxes([1,0]), [3,2], [0,6,1,7,2,8]);
end;

procedure TTestAxisPermutation.TestScalarAndSingletons;
var
  A: TDoubleNDArray;
begin
  CheckPermutation(TDoubleNDArray.FromValues([], [9]).PermuteAxes([]), [], [9]);
  A := TDoubleNDArray.FromValues([2,1,3], [0,1,2,3,4,5]);
  CheckPermutation(A.PermuteAxes([1,0,2]), [1,2,3], A.ToArray);
  CheckPermutation(A.PermuteAxes([0,2,1]), [2,3,1], A.ToArray);
  CheckPermutation(A.PermuteAxes([0,1,2]), A.Shape, A.ToArray);
end;

procedure TTestAxisPermutation.TestEmpty;
var
  A: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([0,2,3], []);
  CheckPermutation(A.PermuteAxes([2,0,1]), [3,0,2], []);
  A := A.Reshape([0,High(SizeInt),High(SizeInt)]);
  CheckPermutation(A.PermuteAxes([2,1,0]), [High(SizeInt),High(SizeInt),0], []);
end;

procedure TTestAxisPermutation.TestInvalid;
var
  A, Invalid: TDoubleNDArray;
  I: Integer;
begin
  Invalid := Default(TDoubleNDArray);
  A := TDoubleNDArray.FromValues([0,2], []);
  for I := 0 to 6 do
  begin
    try
      case I of
        0: A.PermuteAxes([1,1]);
        1: A.PermuteAxes([-1,0]);
        2: A.PermuteAxes([0,2]);
        3: A.PermuteAxes([0]);
        4: A.PermuteAxes([0,1,2]);
        5: Invalid.PermuteAxes([]);
        6: TDoubleNDArray.FromValues([2,1], [1,2]).PermuteAxes([0,0]);
      end;
      Fail('Accepted invalid permutation');
    except
      on ENDArrayError do ;
    end;
  end;
end;

procedure TTestAxisPermutation.TestOwnership;
var
  A, B: TDoubleNDArray;
  D: TSizeIntArray;
  V: TDoubleArray;
begin
  A := TDoubleNDArray.FromValues([2,3], [0,1,2,3,4,5]);
  B := A;
  A := A.PermuteAxes([1,0]);
  D := A.Shape;
  D[0] := 99;
  V := A.ToArray;
  V[1] := -1;
  CheckPermutation(A, [3,2], [0,3,1,4,2,5]);
  V := B.PermuteAxes([0,1]).ToArray;
  V[0] := -1;
  CheckPermutation(B, [2,3], [0,1,2,3,4,5]);
end;

procedure TTestAxisPermutation.TestBits;
const
  Bits: array[0..5] of QWord = (0, QWord(1) shl 63, $7FF0000000000000,
    $7FF8000000000042, $7FF0000000000001, 1);
  Expected: array[0..5] of Integer = (0,3,1,4,2,5);
var
  V: TDoubleArray;
  I: Integer;
  WordBits: QWord;
begin
  SetLength(V, Length(Bits));
  Move(Bits[0], V[0], SizeOf(Bits));
  V := TDoubleNDArray.FromValues([2,3], V).PermuteAxes([1,0]).ToArray;
  for I := 0 to High(V) do
  begin
    Move(V[I], WordBits, SizeOf(WordBits));
    AssertTrue(WordBits = Bits[Expected[I]]);
  end;
end;

procedure TTestAxisPermutation.TestTrial;
var
  A, B: TDoubleNDArray;
  Trial: IDenseDoubleMatrix;
begin
  A := TDoubleNDArray.FromValues([3,2,2], [2,14,8,20, 2,8,5,11, 1.5,4.5,3,6]);
  B := A.PermuteAxes([2,1,0]);
  CheckPermutation(B, [2,2,3], [2,2,1.5, 8,5,3, 14,8,4.5, 20,11,6]);
  Trial := B.Slice(0,1,1).Reshape([2,3]).ToMatrix;
  AssertTrue((Trial[0,0] = 14) and (Trial[1,0] = 20));
  AssertTrue(B.Mean(1).ValueAt([1,0]) = 17);
  AssertTrue(B.Subtract(B.Mean(1,True)).ValueAt([1,0,0]) = -3);
  AssertTrue(B.ArgMax(1).ValueAt([1,0]) = 1);
  AssertTrue(A.Reshape([2,2,3]).Mean(1).ValueAt([1,0]) = 4.75);
end;

initialization
  RegisterTest(TTestAxisPermutation);

end.
