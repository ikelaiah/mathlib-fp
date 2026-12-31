program NDArrayProbe;

{ Input per line: two shapes, each encoded as rank then extents.
  Values are generated locally to avoid a floating-point input format. }

{$mode objfpc}{$H+}{$J-}

uses
  MathBase.SharedTypes, AlgebraLib.DenseMatrices, AlgebraLib.NDArrays;

function ReadArray(Denominator: Integer): TDoubleNDArray;
var
  D: TSizeIntArray;
  V: TDoubleArray;
  R, N, I: SizeInt;
begin
  Read(R);
  SetLength(D, R);
  N := 1;
  for I := 0 to R - 1 do
  begin
    Read(D[I]);
    N := N * D[I];
  end;
  SetLength(V, N);
  for I := 0 to N - 1 do
    V[I] := ((I mod 23) - 9) / Denominator;
  Result := TDoubleNDArray.FromValues(D, V);
end;

procedure PrintArray(const A: TDoubleNDArray);
var
  Extent: SizeInt;
  Value: Double;
begin
  Write(A.Rank);
  for Extent in A.Shape do Write(' ', Extent);
  for Value in A.ToArray do Write(' ', Value:0:16);
  WriteLn;
end;

var
  A, B, Sum: TDoubleNDArray;
begin
  while not EOF do
  begin
    A := ReadArray(7);
    B := ReadArray(11);
    ReadLn;
    try
      Sum := A.Add(B);
    except
      on ENDArrayError do
      begin
        WriteLn('incompatible');
        Continue;
      end;
    end;
    PrintArray(Sum);
    PrintArray(A.Subtract(B));
    PrintArray(A.MultiplyElements(B));
  end;
end.
