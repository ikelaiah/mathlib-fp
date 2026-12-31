unit AlgebraLib.NDArrays;

{ Immutable row-major Double arrays. Only read-only record copies and
  reshapes share values. No dynamic array escapes through the public API. }

{$mode objfpc}{$H+}{$J-}
{$modeswitch advancedrecords}

interface

uses
  SysUtils, MathBase.SharedTypes, AlgebraLib.DenseMatrices;

type
  ENDArrayError = class(Exception);

  TDoubleNDArray = record
  private
    type TOperation = (opAdd, opSubtract, opMultiply);
    var
      FShape: TSizeIntArray;
      FValues: TDoubleArray;
    procedure RequireValid;
    function Combine(const Other: TDoubleNDArray; Op: TOperation): TDoubleNDArray;
  public
    { [] denotes a scalar. A zero-sized axis denotes an empty array. }
    class function FromValues(const Dimensions: array of SizeInt;
      const Values: array of Double): TDoubleNDArray; static;
    class function FromMatrix(const Matrix: IDenseDoubleMatrix): TDoubleNDArray; static;
    function Rank: SizeInt;
    function ElementCount: SizeInt;
    function Shape: TSizeIntArray;
    function ValueAt(const Indices: array of SizeInt): Double;
    function ToArray: TDoubleArray;
    function ToMatrix: IDenseDoubleMatrix;
    function Reshape(const Dimensions: array of SizeInt): TDoubleNDArray;
    { Copy Count positions along Axis. Step must be positive. }
    function Slice(Axis, Start, Count: SizeInt; Step: SizeInt = 1): TDoubleNDArray;
    { Elementwise arithmetic with trailing-axis singleton expansion. }
    function Add(const Other: TDoubleNDArray): TDoubleNDArray;
    function Subtract(const Other: TDoubleNDArray): TDoubleNDArray;
    function MultiplyElements(const Other: TDoubleNDArray): TDoubleNDArray;
  end;

implementation

function CheckedCount(const Dimensions: array of SizeInt): SizeInt;
const
  MaxElements = High(SizeInt) div SizeOf(Double);
var
  I: SizeInt;
begin
  Result := 1;
  { Validate every extent even for an empty array. No strides are needed
    for empty arrays, so the order of a zero and a large extent is immaterial. }
  for I := 0 to High(Dimensions) do
  begin
    if Dimensions[I] < 0 then
      raise ENDArrayError.CreateFmt('Negative extent at axis %d.', [I]);
    if Dimensions[I] = 0 then
      Result := 0;
  end;
  if Result = 0 then Exit;
  for I := 0 to High(Dimensions) do
  begin
    if Result > MaxElements div Dimensions[I] then
      raise ENDArrayError.Create('Array byte count exceeds SizeInt.');
    Result := Result * Dimensions[I];
  end;
end;

function CopyShape(const Dimensions: array of SizeInt): TSizeIntArray;
var
  I: SizeInt;
begin
  Result := nil;
  SetLength(Result, Length(Dimensions));
  for I := 0 to High(Dimensions) do
    Result[I] := Dimensions[I];
end;

procedure TDoubleNDArray.RequireValid;
begin
  if (FShape = nil) and (FValues = nil) then
    raise ENDArrayError.Create('Construct the array before use.');
end;

class function TDoubleNDArray.FromValues(const Dimensions: array of SizeInt;
  const Values: array of Double): TDoubleNDArray;
begin
  if CheckedCount(Dimensions) <> Length(Values) then
    raise ENDArrayError.Create('Value count does not match the array shape.');
  Result.FShape := CopyShape(Dimensions);
  SetLength(Result.FValues, Length(Values));
  if Length(Values) > 0 then
    Move(Values[0], Result.FValues[0], Length(Values) * SizeOf(Double));
end;

class function TDoubleNDArray.FromMatrix(
  const Matrix: IDenseDoubleMatrix): TDoubleNDArray;
var
  Row, Col, N: SizeInt;
begin
  if Matrix = nil then
    raise ENDArrayError.Create('Cannot copy a nil matrix.');
  Result.FShape := CopyShape([Matrix.Rows, Matrix.Cols]);
  N := CheckedCount(Result.FShape);
  SetLength(Result.FValues, N);
  if N = 0 then Exit;
  for Row := 0 to Matrix.Rows - 1 do
    for Col := 0 to Matrix.Cols - 1 do
      Result.FValues[Row * Matrix.Cols + Col] := Matrix[Row, Col];
end;

function TDoubleNDArray.Rank: SizeInt;
begin
  RequireValid;
  Result := Length(FShape);
end;

function TDoubleNDArray.ElementCount: SizeInt;
begin
  RequireValid;
  Result := Length(FValues);
end;

function TDoubleNDArray.Shape: TSizeIntArray;
begin
  RequireValid;
  Result := Copy(FShape);
end;

function TDoubleNDArray.ValueAt(const Indices: array of SizeInt): Double;
var
  I, Offset: SizeInt;
begin
  if Length(Indices) <> Rank then
    raise ENDArrayError.Create('Index count does not match rank.');
  if Length(FValues) = 0 then
    raise ENDArrayError.Create('Cannot index an empty array.');
  Offset := 0;
  for I := 0 to High(FShape) do
  begin
    if (Indices[I] < 0) or (Indices[I] >= FShape[I]) then
      raise ENDArrayError.CreateFmt('Index out of bounds at axis %d.', [I]);
    Offset := Offset * FShape[I] + Indices[I];
  end;
  Result := FValues[Offset];
end;

function TDoubleNDArray.ToArray: TDoubleArray;
begin
  RequireValid;
  Result := Copy(FValues);
end;

function TDoubleNDArray.ToMatrix: IDenseDoubleMatrix;
begin
  if Rank <> 2 then
    raise ENDArrayError.Create('Matrix conversion requires rank two.');
  Result := TDenseDoubleMatrix.FromValues(FShape[0], FShape[1], FValues);
end;

function TDoubleNDArray.Reshape(const Dimensions: array of SizeInt): TDoubleNDArray;
begin
  if CheckedCount(Dimensions) <> ElementCount then
    raise ENDArrayError.Create('Reshape must preserve the element count.');
  Result.FShape := CopyShape(Dimensions);
  Result.FValues := FValues;
end;

function TDoubleNDArray.Slice(Axis, Start, Count, Step: SizeInt): TDoubleNDArray;
var
  Extent, BlockSize, Outer, I, J, Source, Dest: SizeInt;
begin
  RequireValid;
  if (Axis < 0) or (Axis >= Length(FShape)) then
    raise ENDArrayError.Create('Slice axis out of bounds.');
  Extent := FShape[Axis];
  if (Start < 0) or (Start > Extent) or (Count < 0) or (Step <= 0) then
    raise ENDArrayError.Create('Invalid slice start, count or step.');
  { Check the final position without forming Start + (Count - 1) * Step. }
  if (Count > 0) and ((Start = Extent) or
     (Count - 1 > (Extent - 1 - Start) div Step)) then
    raise ENDArrayError.Create('Slice extends past the selected axis.');
  Result.FShape := Copy(FShape);
  Result.FShape[Axis] := Count;
  SetLength(Result.FValues, CheckedCount(Result.FShape));
  if Length(Result.FValues) = 0 then Exit;

  BlockSize := 1;
  for I := Axis + 1 to High(FShape) do
    BlockSize := BlockSize * FShape[I];
  Outer := Length(FValues) div BlockSize div Extent;
  Dest := 0;
  for I := 0 to Outer - 1 do
    for J := 0 to Count - 1 do
    begin
      Source := (I * Extent + Start + J * Step) * BlockSize;
      Move(FValues[Source], Result.FValues[Dest], BlockSize * SizeOf(Double));
      Inc(Dest, BlockSize);
    end;
end;

{ Right-align a nonempty operand. A zero stride repeats a singleton or
  missing axis without creating a copy of the expanded operand. }
function BroadcastStrides(const Dimensions: TSizeIntArray;
  OutputRank: SizeInt): TSizeIntArray;
var
  Axis, Stride: SizeInt;
begin
  Result := nil;
  SetLength(Result, OutputRank);
  Stride := 1;
  for Axis := High(Dimensions) downto 0 do
  begin
    if Dimensions[Axis] > 1 then
      Result[OutputRank - Length(Dimensions) + Axis] := Stride;
    Stride := Stride * Dimensions[Axis];
  end;
end;

function TDoubleNDArray.Combine(const Other: TDoubleNDArray;
  Op: TOperation): TDoubleNDArray;
var
  LeftStep, RightStep, Position: TSizeIntArray;
  R, Axis, LeftExtent, RightExtent, I, Left, Right: SizeInt;
begin
  R := Rank;
  if Other.Rank > R then R := Other.Rank;
  Result.FShape := nil;
  SetLength(Result.FShape, R);
  for Axis := 0 to R - 1 do
  begin
    LeftExtent := 1;
    RightExtent := 1;
    if Axis >= R - Length(FShape) then
      LeftExtent := FShape[Axis - (R - Length(FShape))];
    if Axis >= R - Length(Other.FShape) then
      RightExtent := Other.FShape[Axis - (R - Length(Other.FShape))];
    if (LeftExtent <> RightExtent) and (LeftExtent <> 1) and
       (RightExtent <> 1) then
      raise ENDArrayError.CreateFmt(
        'Cannot broadcast axis %d with extents %d and %d.', [Axis, LeftExtent, RightExtent]);
    if LeftExtent = 1 then Result.FShape[Axis] := RightExtent
    else Result.FShape[Axis] := LeftExtent;
  end;
  SetLength(Result.FValues, CheckedCount(Result.FShape));
  if Length(Result.FValues) = 0 then Exit;

  LeftStep := BroadcastStrides(FShape, R);
  RightStep := BroadcastStrides(Other.FShape, R);
  SetLength(Position, R);
  Left := 0;
  Right := 0;
  for I := 0 to High(Result.FValues) do
  begin
    case Op of
      opAdd: Result.FValues[I] := FValues[Left] + Other.FValues[Right];
      opSubtract: Result.FValues[I] := FValues[Left] - Other.FValues[Right];
      opMultiply: Result.FValues[I] := FValues[Left] * Other.FValues[Right];
    end;
    { Carry from the last axis. Rewind by its actual displacement, so
      offsets stay inside the input even on the final iteration. }
    for Axis := R - 1 downto 0 do
      if Position[Axis] < Result.FShape[Axis] - 1 then
      begin
        Inc(Position[Axis]);
        Inc(Left, LeftStep[Axis]);
        Inc(Right, RightStep[Axis]);
        Break;
      end
      else
      begin
        Dec(Left, Position[Axis] * LeftStep[Axis]);
        Dec(Right, Position[Axis] * RightStep[Axis]);
        Position[Axis] := 0;
      end;
  end;
end;

function TDoubleNDArray.Add(const Other: TDoubleNDArray): TDoubleNDArray;
begin
  Result := Combine(Other, opAdd);
end;

function TDoubleNDArray.Subtract(const Other: TDoubleNDArray): TDoubleNDArray;
begin
  Result := Combine(Other, opSubtract);
end;

function TDoubleNDArray.MultiplyElements(
  const Other: TDoubleNDArray): TDoubleNDArray;
begin
  Result := Combine(Other, opMultiply);
end;

end.
