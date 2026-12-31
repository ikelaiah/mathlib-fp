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

  { Immutable axis coordinates returned by ArgMin and ArgMax. }
  TIndexNDArray = record
  private
    FShape, FIndices: TSizeIntArray;
    procedure RequireValid;
  public
    function Rank: SizeInt;
    function ElementCount: SizeInt;
    function Shape: TSizeIntArray;
    function ValueAt(const Indices: array of SizeInt): SizeInt;
    function ToArray: TSizeIntArray;
  end;

  TDoubleNDArray = record
  private
    type
      TOperation = (opAdd, opSubtract, opMultiply);
      TReduction = (rdSum, rdMean, rdMin, rdMax, rdPopulationVariance,
        rdSampleVariance, rdPopulationStdDev, rdSampleStdDev);
    var
      FShape: TSizeIntArray;
      FValues: TDoubleArray;
    procedure RequireValid;
    function Combine(const Other: TDoubleNDArray; Op: TOperation): TDoubleNDArray;
    function Reduce(Axis: SizeInt; KeepDims: Boolean; Op: TReduction): TDoubleNDArray;
    function ReduceAxes(const Axes: array of SizeInt; KeepDims: Boolean;
      Op: TReduction): TDoubleNDArray;
    function ArgExtreme(Axis: SizeInt; KeepDims, FindMax: Boolean): TIndexNDArray;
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
    { Output axis I comes from input axis Order[I]. }
    function PermuteAxes(const Order: array of SizeInt): TDoubleNDArray;
    { Copy Count positions along Axis. Step must be positive. }
    function Slice(Axis, Start, Count: SizeInt; Step: SizeInt = 1): TDoubleNDArray;
    { Elementwise arithmetic with trailing-axis singleton expansion. }
    function Add(const Other: TDoubleNDArray): TDoubleNDArray;
    function Subtract(const Other: TDoubleNDArray): TDoubleNDArray;
    function MultiplyElements(const Other: TDoubleNDArray): TDoubleNDArray;
    { Reduce one zero-based axis. KeepDims retains it with extent one. }
    function Sum(Axis: SizeInt; KeepDims: Boolean = False): TDoubleNDArray;
    function Mean(Axis: SizeInt; KeepDims: Boolean = False): TDoubleNDArray;
    function Min(Axis: SizeInt; KeepDims: Boolean = False): TDoubleNDArray;
    function Max(Axis: SizeInt; KeepDims: Boolean = False): TDoubleNDArray;
    function ArgMin(Axis: SizeInt; KeepDims: Boolean = False): TIndexNDArray;
    function ArgMax(Axis: SizeInt; KeepDims: Boolean = False): TIndexNDArray;
    function PopulationVariance(Axis: SizeInt; KeepDims: Boolean = False): TDoubleNDArray;
    function SampleVariance(Axis: SizeInt; KeepDims: Boolean = False): TDoubleNDArray;
    function PopulationStandardDeviation(Axis: SizeInt; KeepDims: Boolean = False): TDoubleNDArray;
    function SampleStandardDeviation(Axis: SizeInt; KeepDims: Boolean = False): TDoubleNDArray;
    { Reduce a nonempty set of distinct axes in source order. }
    function Sum(const Axes: array of SizeInt; KeepDims: Boolean = False): TDoubleNDArray;
    function Mean(const Axes: array of SizeInt; KeepDims: Boolean = False): TDoubleNDArray;
    function PopulationVariance(const Axes: array of SizeInt; KeepDims: Boolean = False): TDoubleNDArray;
    function SampleVariance(const Axes: array of SizeInt; KeepDims: Boolean = False): TDoubleNDArray;
    function PopulationStandardDeviation(const Axes: array of SizeInt; KeepDims: Boolean = False): TDoubleNDArray;
    function SampleStandardDeviation(const Axes: array of SizeInt; KeepDims: Boolean = False): TDoubleNDArray;
  end;

implementation

uses
  Math;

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

function FlatOffset(const Dimensions: TSizeIntArray; Count: SizeInt;
  const Indices: array of SizeInt): SizeInt;
var
  I: SizeInt;
begin
  if Length(Indices) <> Length(Dimensions) then
    raise ENDArrayError.Create('Index count does not match rank.');
  if Count = 0 then
    raise ENDArrayError.Create('Cannot index an empty array.');
  Result := 0;
  for I := 0 to High(Dimensions) do
  begin
    if (Indices[I] < 0) or (Indices[I] >= Dimensions[I]) then
      raise ENDArrayError.CreateFmt('Index out of bounds at axis %d.', [I]);
    Result := Result * Dimensions[I] + Indices[I];
  end;
end;

function TDoubleNDArray.ValueAt(const Indices: array of SizeInt): Double;
begin
  RequireValid;
  Result := FValues[FlatOffset(FShape, Length(FValues), Indices)];
end;

procedure TIndexNDArray.RequireValid;
begin
  if (FShape = nil) and (FIndices = nil) then
    raise ENDArrayError.Create('Obtain indices from ArgMin or ArgMax before use.');
end;

function TIndexNDArray.Rank: SizeInt;
begin
  RequireValid;
  Result := Length(FShape);
end;

function TIndexNDArray.ElementCount: SizeInt;
begin
  RequireValid;
  Result := Length(FIndices);
end;

function TIndexNDArray.Shape: TSizeIntArray;
begin
  RequireValid;
  Result := Copy(FShape);
end;

function TIndexNDArray.ValueAt(const Indices: array of SizeInt): SizeInt;
begin
  RequireValid;
  Result := FIndices[FlatOffset(FShape, Length(FIndices), Indices)];
end;

function TIndexNDArray.ToArray: TSizeIntArray;
begin
  RequireValid;
  Result := Copy(FIndices);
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

function TDoubleNDArray.PermuteAxes(const Order: array of SizeInt): TDoubleNDArray;
var
  Position, Steps, Coordinates: TSizeIntArray;
  Output: TDoubleNDArray;
  I, Axis, BlockSize, Last, Source, Dest: SizeInt;
begin
  RequireValid;
  if Length(Order) <> Length(FShape) then
    raise ENDArrayError.Create('Permutation must contain one entry per axis.');
  { One-based output positions leave zero for an unseen input axis. }
  SetLength(Position, Length(Order));
  SetLength(Output.FShape, Length(Order));
  for I := 0 to High(Order) do
  begin
    Axis := Order[I];
    if (Axis < 0) or (Axis >= Length(Order)) then
      raise ENDArrayError.Create('Permutation axis out of bounds.');
    if Position[Axis] <> 0 then
      raise ENDArrayError.Create('Duplicate permutation axis.');
    Position[Axis] := I + 1;
    Output.FShape[I] := FShape[Axis];
  end;
  { A zero extent permits other extents whose product would overflow. }
  if Length(FValues) = 0 then Exit(Output);

  { The input byte count was checked at construction. Map its row-major
    strides to the corresponding output axes. }
  SetLength(Steps, Length(Order));
  BlockSize := 1;
  for I := High(Order) downto 0 do
  begin
    Steps[Position[I] - 1] := BlockSize;
    BlockSize := BlockSize * FShape[I];
  end;

  { Copy contiguous trailing axes together. Singleton axes have no effect
    on flat order, so moving only those axes can share immutable data. }
  Last := High(Order);
  BlockSize := 1;
  while Last >= 0 do
  begin
    if (Output.FShape[Last] > 1) and (Steps[Last] <> BlockSize) then Break;
    BlockSize := BlockSize * Output.FShape[Last];
    Dec(Last);
  end;
  if Last < 0 then
  begin
    Output.FValues := FValues;
    Exit(Output);
  end;

  SetLength(Output.FValues, Length(FValues));
  SetLength(Coordinates, Last + 1);
  Source := 0;
  Dest := 0;
  while Dest < Length(FValues) do
  begin
    Move(FValues[Source], Output.FValues[Dest], BlockSize * SizeOf(Double));
    Inc(Dest, BlockSize);
    { Advance one block in output order. Rewind each completed input axis. }
    for I := Last downto 0 do
    begin
      Inc(Coordinates[I]);
      if Coordinates[I] < Output.FShape[I] then
      begin
        Inc(Source, Steps[I]);
        Break;
      end;
      Dec(Source, (Coordinates[I] - 1) * Steps[I]);
      Coordinates[I] := 0;
    end;
  end;
  Result := Output;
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

type
  TReductionLayout = record
    Shape: TSizeIntArray;
    Count, Width, Stride: SizeInt;
  end;

function ReductionLayout(const Dimensions: TSizeIntArray; Axis: SizeInt;
  KeepDims: Boolean; Required: SizeInt): TReductionLayout;
var
  I: SizeInt;
begin
  if (Axis < 0) or (Axis >= Length(Dimensions)) then
    raise ENDArrayError.Create('Reduction axis out of bounds.');
  Result.Width := Dimensions[Axis];
  Result.Shape := Copy(Dimensions);
  if KeepDims then Result.Shape[Axis] := 1
  else Delete(Result.Shape, Axis, 1);
  { Removing a zero extent can expose an oversized output. If another
    zero remains there are no lines, even for sample statistics. }
  Result.Count := CheckedCount(Result.Shape);
  Result.Stride := 1;
  if Result.Count = 0 then Exit;
  if Result.Width < Required then
    raise ENDArrayError.CreateFmt('Reduction requires at least %d values per line.', [Required]);
  for I := Axis + 1 to High(Dimensions) do
    Result.Stride := Result.Stride * Dimensions[I];
end;

function LineStart(const L: TReductionLayout; I: SizeInt): SizeInt; inline;
begin
  Result := (I div L.Stride) * L.Width * L.Stride + I mod L.Stride;
end;

procedure CheckFinite(X: Double); inline;
begin
  if IsNan(X) or IsInfinite(X) then
    raise ENDArrayError.Create('Reductions require finite values.');
end;

function ExtremeIndex(const Values: TDoubleArray; Base, N, Step: SizeInt;
  FindMax: Boolean): SizeInt;
var
  K: SizeInt;
  Best, X: Double;
begin
  Result := 0;
  Best := Values[Base];
  CheckFinite(Best);
  for K := 1 to N - 1 do
  begin
    X := Values[Base + K * Step];
    CheckFinite(X);
    if (FindMax and (X > Best)) or (not FindMax and (X < Best)) then
    begin
      Best := X;
      Result := K;
    end;
  end;
end;

function TDoubleNDArray.ArgExtreme(Axis: SizeInt; KeepDims, FindMax: Boolean): TIndexNDArray;
var
  L: TReductionLayout;
  I: SizeInt;
begin
  RequireValid;
  L := ReductionLayout(FShape, Axis, KeepDims, 1);
  Result.FShape := L.Shape;
  SetLength(Result.FIndices, L.Count);
  for I := 0 to L.Count - 1 do
    Result.FIndices[I] := ExtremeIndex(FValues, LineStart(L, I), L.Width, L.Stride, FindMax);
end;

{ Neumaier compensation also accounts for terms larger than the running sum. }
procedure AddTerm(X: Double; var Total, Correction: Double); inline;
var
  Next: Double;
begin
  Next := Total + X;
  if Abs(Total) >= Abs(X) then
    Correction := Correction + ((Total - Next) + X)
  else
    Correction := Correction + ((X - Next) + Total);
  Total := Next;
end;

function LineMagnitude(const Values: TDoubleArray; Base, N, Step: SizeInt): Double;
var
  K: SizeInt;
  X: Double;
begin
  Result := 0;
  for K := 0 to N - 1 do
  begin
    X := Values[Base + K * Step];
    CheckFinite(X);
    if Abs(X) > Result then Result := Abs(X);
  end;
end;

type
  TReductionKind = TDoubleNDArray.TReduction;
  TAxisStep = record
    Extent, Stride: SizeInt;
  end;
  TAxisSteps = array of TAxisStep;
  TGroupLayout = record
    Width, Step, Blocks, BlockStep: SizeInt;
    Outer: TAxisSteps;
  end;

{ Steps are stored fastest first. Only non-singleton extents contribute. }
function OffsetAt(const Steps: TAxisSteps; Index: SizeInt): SizeInt;
var
  I: SizeInt;
begin
  Result := 0;
  for I := 0 to High(Steps) do
  begin
    if Index = 0 then Break;
    Inc(Result, (Index mod Steps[I].Extent) * Steps[I].Stride);
    Index := Index div Steps[I].Extent;
  end;
end;

function BlockStart(const G: TGroupLayout; Base, J: SizeInt): SizeInt; inline;
begin
  if G.BlockStep <> 0 then Result := Base + J * G.BlockStep
  else Result := Base + OffsetAt(G.Outer, J);
end;

{ Consume the first line directly so a single-axis reduction needs no
  block-index calculation. Later lines share its accumulators. }
procedure SumLine(const Values: TDoubleArray; Base, Width, Step: SizeInt;
  Scale: Double; var Total, Correction: Double); inline;
var
  K: SizeInt;
begin
  for K := 0 to Width - 1 do
    AddTerm(Values[Base + K * Step] * Scale, Total, Correction);
end;

procedure CenterLine(const Values: TDoubleArray; Base, Width, Step: SizeInt;
  Scale, Center: Double; var Residual, Remainder, Squares, Extra: Double); inline;
var
  K: SizeInt;
  D: Double;
begin
  for K := 0 to Width - 1 do
  begin
    D := Values[Base + K * Step] * Scale - Center;
    AddTerm(D, Residual, Remainder);
    AddTerm(D * D, Squares, Extra);
  end;
end;

function ScaledSum(const Values: TDoubleArray; const G: TGroupLayout;
  Start: SizeInt; Scale: Double): Double;
var
  J: SizeInt;
  Total, Correction: Double;
begin
  Total := 0;
  Correction := 0;
  SumLine(Values, Start, G.Width, G.Step, Scale, Total, Correction);
  for J := 1 to G.Blocks - 1 do
    SumLine(Values, BlockStart(G, Start, J), G.Width, G.Step, Scale, Total, Correction);
  Result := Total + Correction;
end;

function ScaledVariance(const Values: TDoubleArray; const G: TGroupLayout;
  Start, N: SizeInt; Scale, Center: Double; Sample: Boolean): Double;
var
  J: SizeInt;
  Residual, Remainder, Squares, Extra: Double;
begin
  Residual := 0;
  Remainder := 0;
  Squares := 0;
  Extra := 0;
  CenterLine(Values, Start, G.Width, G.Step, Scale, Center, Residual,
    Remainder, Squares, Extra);
  for J := 1 to G.Blocks - 1 do
    CenterLine(Values, BlockStart(G, Start, J), G.Width, G.Step, Scale,
      Center, Residual, Remainder, Squares, Extra);
  { One correction and divisor across the entire group. }
  Residual := Residual + Remainder;
  Result := ((Squares + Extra) - Residual * (Residual / N)) / (N - Ord(Sample));
  if Result < 0 then Result := 0;
end;

function Unscale(X, Scale: Double): Double; inline;
const
  Limit: Double = MaxDouble;
begin
  if (Scale < 1) and (Abs(X) > Limit * Scale) then
    raise ENDArrayError.Create('Reduction result exceeds the Double range.');
  Result := X / Scale;
end;

function GroupStatistic(const Values: TDoubleArray; const G: TGroupLayout;
  Base, N: SizeInt; Op: TReductionKind): Double;
var
  J: SizeInt;
  Peak, Scale, X: Double;
begin
  Peak := LineMagnitude(Values, Base, G.Width, G.Step);
  for J := 1 to G.Blocks - 1 do
  begin
    X := LineMagnitude(Values, BlockStart(G, Base, J), G.Width, G.Step);
    if X > Peak then Peak := X;
  end;
  if Peak = 0 then Exit(0);
  { Exact binary scaling leaves room for up to 2^60 elements. For
    moments also keep squared deviations away from the range limits. }
  Scale := 1;
  if Op in [TReductionKind.rdSum, TReductionKind.rdMean] then
  begin
    if Peak > 1e288 then
      while Scale * N > 1 do Scale := Scale * 0.5;
  end
  else if Peak > 1e130 then Scale := IntPower(2, -600)
  else if Peak < 1e-120 then Scale := IntPower(2, 700);
  X := ScaledSum(Values, G, Base, Scale);
  if Op <> TReductionKind.rdSum then
  begin
    X := X / N;
    { A rounded average cannot exceed the magnitude of every input. }
    if Abs(X) > Peak * Scale then
      if X < 0 then X := -Peak * Scale else X := Peak * Scale;
    if Op <> TReductionKind.rdMean then
    begin
      X := ScaledVariance(Values, G, Base, N, Scale, X,
        Op in [TReductionKind.rdSampleVariance, TReductionKind.rdSampleStdDev]);
      if Op in [TReductionKind.rdPopulationStdDev, TReductionKind.rdSampleStdDev] then X := Sqrt(X)
      else X := Unscale(X, Scale);
    end;
  end;
  Result := Unscale(X, Scale);
end;

function TDoubleNDArray.Reduce(Axis: SizeInt; KeepDims: Boolean;
  Op: TReduction): TDoubleNDArray;
var
  L: TReductionLayout;
  Required, I, Base, K: SizeInt;
  G: TGroupLayout;
begin
  RequireValid;
  case Op of
    rdSum: Required := 0;
    rdSampleVariance, rdSampleStdDev: Required := 2;
    else Required := 1;
  end;
  L := ReductionLayout(FShape, Axis, KeepDims, Required);
  Result.FShape := L.Shape;
  Result.FValues := nil;
  SetLength(Result.FValues, L.Count);
  if L.Width = 0 then Exit;  { Empty sums are initialized to zero. }
  G.Width := L.Width;
  G.Step := L.Stride;
  G.Blocks := 1;
  G.BlockStep := 1;
  for I := 0 to L.Count - 1 do
  begin
    Base := LineStart(L, I);
    if Op in [rdMin, rdMax] then
    begin
      K := ExtremeIndex(FValues, Base, L.Width, L.Stride, Op = rdMax);
      Result.FValues[I] := FValues[Base + K * L.Stride];
      Continue;
    end;
    Result.FValues[I] := GroupStatistic(FValues, G, Base, L.Width, Op);
  end;
end;

function TDoubleNDArray.ReduceAxes(const Axes: array of SizeInt;
  KeepDims: Boolean; Op: TReduction): TDoubleNDArray;
var
  Selected: array of Boolean;
  Retained: TAxisSteps;
  G: TGroupLayout;
  Axis, I, J, Last, Tail, Count, N, Stride, OuterCount, RetainedCount: SizeInt;
begin
  RequireValid;
  if Length(Axes) = 1 then Exit(Reduce(Axes[0], KeepDims, Op));
  if (Length(Axes) = 0) or (Length(Axes) > Length(FShape)) then
    raise ENDArrayError.Create('Expected a nonempty set of array axes.');
  SetLength(Selected, Length(FShape));
  Last := -1;
  for Axis in Axes do
  begin
    if (Axis < 0) or (Axis >= Length(FShape)) then
      raise ENDArrayError.Create('Reduction axis out of bounds.');
    if Selected[Axis] then raise ENDArrayError.Create('Duplicate reduction axis.');
    Selected[Axis] := True;
    if Axis > Last then Last := Axis;
  end;

  if KeepDims then SetLength(Result.FShape, Length(FShape))
  else SetLength(Result.FShape, Length(FShape) - Length(Axes));
  J := 0;
  for I := 0 to High(FShape) do
  begin
    if Selected[I] and not KeepDims then Continue;
    if Selected[I] then Result.FShape[J] := 1 else Result.FShape[J] := FShape[I];
    Inc(J);
  end;
  { Removing the only zero can expose an oversized result. A retained
    zero means there are no groups, even if selected extents are huge. }
  Count := CheckedCount(Result.FShape);
  Result.FValues := nil;
  if Count = 0 then Exit;
  N := Length(FValues) div Count;
  if (Op <> rdSum) and (N = 0) then
    raise ENDArrayError.Create('Reduction requires observations.');
  if (Op in [rdSampleVariance, rdSampleStdDev]) and (N < 2) then
    raise ENDArrayError.Create('Sample statistics require two observations.');
  SetLength(Result.FValues, Count);
  if N = 0 then Exit;

  { The trailing run of selected axes forms a single strided block.
    Adjacent axes therefore use exactly the same line kernel as one axis. }
  Tail := Last;
  G.Width := 1;
  while (Tail >= 0) and Selected[Tail] do
  begin
    G.Width := G.Width * FShape[Tail];
    Dec(Tail);
  end;
  G.Blocks := N div G.Width;
  SetLength(Retained, Length(FShape) - Length(Axes));
  SetLength(G.Outer, Length(Axes) - (Last - Tail));
  OuterCount := 0;
  RetainedCount := 0;
  Stride := 1;
  for I := High(FShape) downto 0 do
  begin
    if I = Last then G.Step := Stride;
    if FShape[I] > 1 then
    begin
      if not Selected[I] then
      begin
        Retained[RetainedCount].Extent := FShape[I];
        Retained[RetainedCount].Stride := Stride;
        Inc(RetainedCount);
      end
      else if I <= Tail then
      begin
        G.Outer[OuterCount].Extent := FShape[I];
        G.Outer[OuterCount].Stride := Stride;
        Inc(OuterCount);
      end;
    end;
    Stride := Stride * FShape[I];
  end;
  SetLength(Retained, RetainedCount);
  SetLength(G.Outer, OuterCount);
  case OuterCount of
    0: G.BlockStep := 1;
    1: G.BlockStep := G.Outer[0].Stride;
    else G.BlockStep := 0;
  end;
  for I := 0 to Count - 1 do
    Result.FValues[I] := GroupStatistic(FValues, G, OffsetAt(Retained, I), N, Op);
end;

function TDoubleNDArray.Sum(Axis: SizeInt; KeepDims: Boolean): TDoubleNDArray;
begin
  Result := Reduce(Axis, KeepDims, rdSum);
end;

function TDoubleNDArray.Mean(Axis: SizeInt; KeepDims: Boolean): TDoubleNDArray;
begin
  Result := Reduce(Axis, KeepDims, rdMean);
end;

function TDoubleNDArray.Min(Axis: SizeInt; KeepDims: Boolean): TDoubleNDArray;
begin
  Result := Reduce(Axis, KeepDims, rdMin);
end;

function TDoubleNDArray.Max(Axis: SizeInt; KeepDims: Boolean): TDoubleNDArray;
begin
  Result := Reduce(Axis, KeepDims, rdMax);
end;

function TDoubleNDArray.ArgMin(Axis: SizeInt; KeepDims: Boolean): TIndexNDArray;
begin
  Result := ArgExtreme(Axis, KeepDims, False);
end;

function TDoubleNDArray.ArgMax(Axis: SizeInt; KeepDims: Boolean): TIndexNDArray;
begin
  Result := ArgExtreme(Axis, KeepDims, True);
end;

function TDoubleNDArray.PopulationVariance(
  Axis: SizeInt; KeepDims: Boolean): TDoubleNDArray;
begin
  Result := Reduce(Axis, KeepDims, rdPopulationVariance);
end;

function TDoubleNDArray.SampleVariance(Axis: SizeInt; KeepDims: Boolean): TDoubleNDArray;
begin
  Result := Reduce(Axis, KeepDims, rdSampleVariance);
end;

function TDoubleNDArray.PopulationStandardDeviation(
  Axis: SizeInt; KeepDims: Boolean): TDoubleNDArray;
begin
  Result := Reduce(Axis, KeepDims, rdPopulationStdDev);
end;

function TDoubleNDArray.SampleStandardDeviation(
  Axis: SizeInt; KeepDims: Boolean): TDoubleNDArray;
begin
  Result := Reduce(Axis, KeepDims, rdSampleStdDev);
end;


function TDoubleNDArray.Sum(
  const Axes: array of SizeInt; KeepDims: Boolean): TDoubleNDArray;
begin
  Result := ReduceAxes(Axes, KeepDims, rdSum);
end;

function TDoubleNDArray.Mean(
  const Axes: array of SizeInt; KeepDims: Boolean): TDoubleNDArray;
begin
  Result := ReduceAxes(Axes, KeepDims, rdMean);
end;

function TDoubleNDArray.PopulationVariance(
  const Axes: array of SizeInt; KeepDims: Boolean): TDoubleNDArray;
begin
  Result := ReduceAxes(Axes, KeepDims, rdPopulationVariance);
end;

function TDoubleNDArray.SampleVariance(
  const Axes: array of SizeInt; KeepDims: Boolean): TDoubleNDArray;
begin
  Result := ReduceAxes(Axes, KeepDims, rdSampleVariance);
end;

function TDoubleNDArray.PopulationStandardDeviation(
  const Axes: array of SizeInt; KeepDims: Boolean): TDoubleNDArray;
begin
  Result := ReduceAxes(Axes, KeepDims, rdPopulationStdDev);
end;

function TDoubleNDArray.SampleStandardDeviation(
  const Axes: array of SizeInt; KeepDims: Boolean): TDoubleNDArray;
begin
  Result := ReduceAxes(Axes, KeepDims, rdSampleStdDev);
end;

end.
