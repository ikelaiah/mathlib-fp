unit TestArrayReductions;

{$mode objfpc}{$H+}{$J-}

interface

uses
  Math, fpcunit, testregistry, MathBase.SharedTypes,
  AlgebraLib.DenseMatrices, AlgebraLib.NDArrays;

type
  TTestArrayReductions = class(TTestCase)
  published
    procedure TestAxisOrder;
    procedure TestCenterTrials;
    procedure TestFirstIndices;
    procedure TestIndexOwnership;
    procedure TestVectorToScalar;
    procedure TestPopulationAndSample;
    procedure TestCompensation;
    procedure TestRoundedCenter;
    procedure TestRange;
    procedure TestEmptyLines;
    procedure TestEmptyOutput;
    procedure TestSingleton;
    procedure TestInvalidAxisAndSize;
    procedure TestNonfinite;
  end;

implementation

procedure CheckArray(const A: TDoubleNDArray; const D: array of SizeInt;
  const V: array of Double);
var
  Shape: TSizeIntArray;
  Values: TDoubleArray;
  I: SizeInt;
begin
  Shape := A.Shape;
  Values := A.ToArray;
  TAssert.AssertTrue((Length(Shape) = Length(D)) and (A.Rank = Length(D)));
  TAssert.AssertTrue((Length(Values) = Length(V)) and (A.ElementCount = Length(V)));
  for I := 0 to High(D) do TAssert.AssertTrue(Shape[I] = D[I]);
  for I := 0 to High(V) do TAssert.AssertTrue(Values[I] = V[I]);
end;

procedure CheckIndices(const A: TIndexNDArray; const D, V: array of SizeInt);
var
  Shape, Values: TSizeIntArray;
  I: SizeInt;
begin
  Shape := A.Shape;
  Values := A.ToArray;
  TAssert.AssertTrue((Length(Shape) = Length(D)) and (A.Rank = Length(D)));
  TAssert.AssertTrue((Length(Values) = Length(V)) and (A.ElementCount = Length(V)));
  for I := 0 to High(D) do TAssert.AssertTrue(Shape[I] = D[I]);
  for I := 0 to High(V) do TAssert.AssertTrue(Values[I] = V[I]);
end;

procedure TTestArrayReductions.TestAxisOrder;
var
  A: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([2,2,3], [1,2,3, 4,5,6, 7,8,9, 10,11,12]);
  CheckArray(A.Sum(0), [2,3], [8,10,12,14,16,18]);
  CheckArray(A.Sum(1, True), [2,1,3], [5,7,9,17,19,21]);
  CheckArray(A.Sum(2), [2,2], [6,15,24,33]);
  CheckArray(A.Slice(2,0,2,2).Mean(2), [2,2], [2,5,8,11]);
  CheckArray(A.Sum(1).Sum(0).Sum(0), [], [78]);
  AssertTrue(A.ValueAt([1,0,2]) = 9);
end;

procedure TTestArrayReductions.TestCenterTrials;
var
  A, Centered: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([2,2,3],
    [2,2,1.5, 8,5,3, 14,8,4.5, 20,11,6]);
  CheckArray(A.Mean(1, True), [2,1,3], [5,3.5,2.25, 17,9.5,5.25]);
  Centered := A.Subtract(A.Mean(1, True));
  AssertTrue(Centered.ValueAt([1,0,0]) = -3);
  CheckArray(Centered.Mean(1), [2,3], [0,0,0,0,0,0]);
  AssertTrue(A.Subtract(A.Mean(1)).ValueAt([1,0,0]) = 9);
end;

procedure TTestArrayReductions.TestFirstIndices;
var
  A: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([2,3,2],
    [3,1, 1,5, 1,5,  -2,4, -2,0, 9,4]);
  CheckArray(A.Min(1), [2,2], [1,1,-2,0]);
  CheckArray(A.Max(1, True), [2,1,2], [3,5,9,4]);
  CheckIndices(A.ArgMin(1, True), [2,1,2], [1,0,0,1]);
  CheckIndices(A.ArgMax(1), [2,2], [0,1,2,0]);
  CheckIndices(A.ArgMax(0), [3,2], [0,1,0,0,1,0]);
  CheckIndices(A.ArgMin(2), [2,3], [1,0,0,0,0,1]);
end;

procedure TTestArrayReductions.TestIndexOwnership;
var
  A, B, Invalid: TIndexNDArray;
  V, D: TSizeIntArray;
  I: Integer;
begin
  Invalid := Default(TIndexNDArray);
  A := TDoubleNDArray.FromValues([2,2], [2,8,5,4]).ArgMax(1);
  B := A;
  V := A.ToArray;
  D := B.Shape;
  V[0] := 0;
  D[0] := 100;
  CheckIndices(B, [2], [1,0]);
  AssertTrue(A.ValueAt([0]) = 1);
  for I := 0 to 5 do
  begin
    try
      case I of
        0: A.ValueAt([-1]);
        1: A.ValueAt([2]);
        2: A.ValueAt([]);
        3: Invalid.Shape;
        4: Invalid.ToArray;
        5: Invalid.ValueAt([]);
      end;
      Fail('Invalid index result access');
    except
      on ENDArrayError do ;
    end;
  end;
end;

procedure TTestArrayReductions.TestVectorToScalar;
var
  A: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([4], [2,5,5,-1]);
  CheckArray(A.Mean(0), [], [2.75]);
  CheckIndices(A.ArgMin(0), [], [3]);
  AssertTrue(A.ArgMax(0).ValueAt([]) = 1);
  CheckIndices(A.ArgMax(0, True), [1], [1]);
  A := A.Sum(0);
  AssertTrue(A.ValueAt([]) = 11);
end;

procedure TTestArrayReductions.TestPopulationAndSample;
var
  A: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([3,2], [1,8, 3,8, 5,8]);
  CheckArray(A.SampleVariance(0, True), [1,2], [4,0]);
  CheckArray(A.SampleStandardDeviation(0), [2], [2,0]);
  AssertEquals(Double(8) / 3, A.PopulationVariance(0).ValueAt([0]), 1e-14);
  AssertEquals(Sqrt(Double(8) / 3), A.PopulationStandardDeviation(0, True).ValueAt([0,0]), 1e-14);
  CheckArray(A.PopulationVariance(1), [3], [12.25,6.25,2.25]);
end;

procedure TTestArrayReductions.TestCompensation;
var
  A: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([3,2], [1e16,1, 1,1e16, -1e16,-1e16]);
  CheckArray(A.Sum(0), [2], [1,1]);
  AssertEquals(Double(1) / 3, A.Mean(0).ValueAt([0]), 1e-15);
  CheckArray(TDoubleNDArray.FromValues([3], [0.1,0.1,0.1]).SampleVariance(0), [], [0]);
end;

procedure TTestArrayReductions.TestRoundedCenter;
var
  A: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([2], [1e16,10000000000000002.0]);
  CheckArray(A.SampleVariance(0), [], [2]);
  CheckArray(A.PopulationVariance(0), [], [1]);
  CheckArray(A.PopulationStandardDeviation(0), [], [1]);
  AssertEquals(Sqrt(Double(2)), A.SampleStandardDeviation(0).ValueAt([]), 1e-14);
end;

procedure TTestArrayReductions.TestRange;
const
  Largest: Double = MaxDouble;
var
  A: TDoubleNDArray;
  I: Integer;
begin
  A := TDoubleNDArray.FromValues([3], [Largest,Largest,Largest]);
  CheckArray(A.Mean(0), [], [Largest]);
  CheckArray(A.PopulationVariance(0), [], [0]);
  CheckArray(TDoubleNDArray.FromValues([3], [Largest,1,-Largest]).Sum(0), [], [1]);
  A := TDoubleNDArray.FromValues([2], [Largest,-Largest]);
  CheckArray(A.PopulationStandardDeviation(0), [], [Largest]);
  for I := 0 to 2 do
  begin
    try
      case I of
        0: TDoubleNDArray.FromValues([2], [Largest,Largest]).Sum(0);
        1: A.PopulationVariance(0);
        2: A.SampleStandardDeviation(0);
      end;
      Fail('Expected overflow');
    except
      on ENDArrayError do ;
    end;
  end;
  A := TDoubleNDArray.FromValues([2], [1e154,-1e154]);
  AssertEquals(1.0, A.PopulationVariance(0).ValueAt([]) / 1e308, 1e-14);
  A := TDoubleNDArray.FromValues([2], [1e-200,-1e-200]);
  CheckArray(A.PopulationVariance(0), [], [0]);
  AssertEquals(1.0, A.PopulationStandardDeviation(0).ValueAt([]) / 1e-200, 1e-14);
end;

procedure TTestArrayReductions.TestEmptyLines;
var
  A: TDoubleNDArray;
  I: Integer;
begin
  A := TDoubleNDArray.FromValues([2,0,3], []);
  CheckArray(A.Sum(1, True), [2,1,3], [0,0,0,0,0,0]);
  CheckArray(A.Reshape([0]).Sum(0), [], [0]);
  for I := 0 to 8 do
  begin
    try
      case I of
        0: A.Mean(1);
        1: A.Min(1);
        2: A.Max(1);
        3: A.ArgMin(1);
        4: A.ArgMax(1);
        5: A.PopulationVariance(1);
        6: A.PopulationStandardDeviation(1);
        7: A.SampleVariance(1);
        8: A.SampleStandardDeviation(1);
      end;
      Fail('Accepted an empty line');
    except
      on ENDArrayError do ;
    end;
  end;
end;

procedure TTestArrayReductions.TestEmptyOutput;
var
  A: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([0,1,0], []);
  CheckArray(A.SampleVariance(1), [0,0], []);
  CheckArray(A.Mean(2, True), [0,1,1], []);
  CheckIndices(A.ArgMax(0), [1,0], []);
  A := A.Reshape([0,High(SizeInt),High(SizeInt),0]);
  CheckArray(A.Min(0), [High(SizeInt),High(SizeInt),0], []);
end;

procedure TTestArrayReductions.TestSingleton;
var
  A: TDoubleNDArray;
begin
  A := TDoubleNDArray.FromValues([2,1], [5,-1]);
  CheckArray(A.PopulationVariance(1), [2], [0,0]);
  CheckArray(A.PopulationStandardDeviation(1), [2], [0,0]);
  CheckIndices(A.ArgMin(1), [2], [0,0]);
  try
    A.SampleVariance(1);
    Fail('Sample variance of one value');
  except
    on ENDArrayError do ;
  end;
  try
    A.SampleStandardDeviation(1);
    Fail('Sample deviation of one value');
  except
    on ENDArrayError do ;
  end;
end;

procedure TTestArrayReductions.TestInvalidAxisAndSize;
var
  A, Invalid: TDoubleNDArray;
  I: Integer;
begin
  Invalid := Default(TDoubleNDArray);
  A := TDoubleNDArray.FromValues([High(SizeInt),0,2], []);
  for I := 0 to 6 do
  begin
    try
      case I of
        0: Invalid.Sum(0);
        1: Invalid.ArgMax(0);
        2: A.Mean(-1);
        3: A.ArgMin(3);
        4: A.Sum(1);
        5: A.Max(1, True);
        6: TDoubleNDArray.FromValues([], [1]).Mean(0);
      end;
      Fail('Expected axis or size error');
    except
      on ENDArrayError do ;
    end;
  end;
end;

procedure TTestArrayReductions.TestNonfinite;
const
  Bad: array[0..2] of Double = (Infinity, NaN, NegInfinity);
var
  A: TDoubleNDArray;
  I, J: Integer;
begin
  { A second invalid value could mask a missed check on the first. }
  for J := Low(Bad) to High(Bad) do
  begin
    A := TDoubleNDArray.FromValues([2,2], [1,2,3,Bad[J]]);
    for I := 0 to 5 do
    begin
      try
        case I of
          0: A.Sum(1);
          1: A.Mean(0);
          2: A.Max(1);
          3: A.ArgMin(0);
          4: A.SampleVariance(1);
          5: A.PopulationStandardDeviation(0);
        end;
        Fail('Expected a nonfinite input error');
      except
        on ENDArrayError do ;
      end;
    end;
  end;
end;

initialization
  RegisterTest(TTestArrayReductions);

end.
