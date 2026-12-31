program ArrayReductionProbe;

{ Public API adapter for the Phase 1 reference cases. Each result has
  the sum's shape. Return one row per output position to the driver. }
{$mode objfpc}{$H+}{$J-}

uses
  SysUtils, MathBase.SharedTypes, AlgebraLib.DenseMatrices, AlgebraLib.NDArrays;

procedure Probe;
var
  Dimensions, OutputShape, Lo, Hi: TSizeIntArray;
  Input, Sums, Means, Minima, Maxima, PopVar, PopStd, SampleVar, SampleStd: TDoubleArray;
  A, Total: TDoubleNDArray;
  R, Axis, Keep, N, I, Width: SizeInt;
  KeepDims: Boolean;

  procedure CheckShape(const Shape: TSizeIntArray);
  var
    J: SizeInt;
  begin
    if Length(Shape) <> Length(OutputShape) then
      raise Exception.Create('Reduction rank mismatch');
    for J := 0 to High(Shape) do
      if Shape[J] <> OutputShape[J] then
        raise Exception.Create('Reduction extent mismatch');
  end;

  function Values(const B: TDoubleNDArray): TDoubleArray;
  begin
    CheckShape(B.Shape);
    Result := B.ToArray;
  end;

  function Indices(const B: TIndexNDArray): TSizeIntArray;
  begin
    CheckShape(B.Shape);
    Result := B.ToArray;
  end;

begin
  Read(R);
  SetLength(Dimensions, R);
  for I := 0 to R - 1 do Read(Dimensions[I]);
  Read(Axis, Keep, N);
  KeepDims := Keep <> 0;
  SetLength(Input, N);
  for I := 0 to N - 1 do Read(Input[I]);
  ReadLn;
  A := TDoubleNDArray.FromValues(Dimensions, Input);
  try
    Total := A.Sum(Axis, KeepDims);
  except
    on ENDArrayError do
    begin
      if (Axis < 0) or (Axis >= R) then WriteLn('axis')
      else WriteLn('size');
      Exit;
    end;
  end;
  OutputShape := Total.Shape;
  Sums := Total.ToArray;
  Write(Total.Rank);
  for I := 0 to High(OutputShape) do Write(' ', OutputShape[I]);
  WriteLn(' ', Total.ElementCount);

  Width := Dimensions[Axis];
  if (Width > 0) or (Total.ElementCount = 0) then
  begin
    Means := Values(A.Mean(Axis, KeepDims));
    Minima := Values(A.Min(Axis, KeepDims));
    Maxima := Values(A.Max(Axis, KeepDims));
    Lo := Indices(A.ArgMin(Axis, KeepDims));
    Hi := Indices(A.ArgMax(Axis, KeepDims));
    PopVar := Values(A.PopulationVariance(Axis, KeepDims));
    PopStd := Values(A.PopulationStandardDeviation(Axis, KeepDims));
  end;
  if (Width > 1) or (Total.ElementCount = 0) then
  begin
    SampleVar := Values(A.SampleVariance(Axis, KeepDims));
    SampleStd := Values(A.SampleStandardDeviation(Axis, KeepDims));
  end;
  for I := 0 to High(Sums) do
  begin
    Write(Sums[I]);
    if Width > 0 then
      Write(' ', Means[I], ' ', Minima[I], ' ', Maxima[I],
        ' ', Lo[I], ' ', Hi[I], ' ', PopVar[I], ' ', PopStd[I]);
    if Width > 1 then Write(' ', SampleVar[I], ' ', SampleStd[I]);
    WriteLn;
  end;
end;

begin
  while not EOF do Probe;
end.
