{ Inserted only into a temporary copy of AlgebraLib.NDArrays by the
  feasibility driver. The numeric selector belongs to the probe protocol. }
function TDoubleNDArray.ProbeReduce(const Axes: array of SizeInt;
  Keep: Boolean; Operation: SizeInt): TDoubleNDArray;
const
  Ops: array[0..5] of TReduction = (rdSum, rdMean, rdPopulationVariance,
    rdSampleVariance, rdPopulationStdDev, rdSampleStdDev);
var
  Selected: array of Boolean;
  Stride, Coord, ShapeOut, Flat: TSizeIntArray;
  Axis, First, Last, Tail, I, J, Groups, N, Width, Step, Base, Block, K: SizeInt;
  Blocks, BlockStep, NextBase: SizeInt;
  Peak, Scale, Total, Extra, X, D, Residual, Correction: Double;
  Sample: Boolean;
  Rows: TDoubleNDArray;

  { The outer selected and retained axes use disjoint digits. A complete
    pass rewinds the selected digits and leaves the retained ones intact. }
  procedure Advance(var Offset: SizeInt; Start: SizeInt; Reducing: Boolean);
  var
    P: SizeInt;
  begin
    for P := Start downto 0 do
      if Selected[P] = Reducing then
      begin
        if Coord[P] < FShape[P] - 1 then
        begin
          Inc(Coord[P]);
          Inc(Offset, Stride[P]);
          Exit;
        end;
        Dec(Offset, Coord[P] * Stride[P]);
        Coord[P] := 0;
      end;
  end;

begin
  RequireValid;
  if (Length(Axes) = 0) or (Length(Axes) > Length(FShape)) then
    raise ENDArrayError.Create('Invalid axis count');
  SetLength(Selected, Length(FShape));
  First := Length(FShape);
  Last := -1;
  for Axis in Axes do
  begin
    if (Axis < 0) or (Axis >= Length(FShape)) then
      raise ENDArrayError.Create('Invalid axis');
    if Selected[Axis] then raise ENDArrayError.Create('Duplicate axis');
    Selected[Axis] := True;
    if Axis < First then First := Axis;
    if Axis > Last then Last := Axis;
  end;
  if Length(Axes) = 1 then Exit(Reduce(First, Keep, Ops[Operation]));

  if Keep then SetLength(ShapeOut, Length(FShape))
  else SetLength(ShapeOut, Length(FShape) - Length(Axes));
  J := 0;
  for I := 0 to High(FShape) do
  begin
    if Selected[I] and not Keep then Continue;
    if Selected[I] then ShapeOut[J] := 1 else ShapeOut[J] := FShape[I];
    Inc(J);
  end;
  Groups := CheckedCount(ShapeOut);
  Result.FShape := ShapeOut;
  Result.FValues := nil;
  if Groups = 0 then Exit;
  N := Length(FValues) div Groups;
  Sample := Operation in [3, 5];
  if (Operation <> 0) and (N < 1 + Ord(Sample)) then
    raise ENDArrayError.Create('Insufficient observations');
  if N = 0 then
  begin
    SetLength(Result.FValues, Groups);
    Exit;
  end;

  { Adjacent axes collapse into one strided line without copying values. }
  if Last - First + 1 = Length(Axes) then
  begin
    Flat := Copy(FShape);
    Delete(Flat, First + 1, Last - First);
    Flat[First] := N;
    Rows := Reshape(Flat).Reduce(First, False, Ops[Operation]);
    Result.FValues := Rows.FValues;
    Exit;
  end;

  SetLength(Result.FValues, Groups);
  SetLength(Stride, Length(FShape));
  SetLength(Coord, Length(FShape));
  Step := 1;
  for I := High(FShape) downto 0 do
  begin
    Stride[I] := Step;
    Step := Step * FShape[I];
  end;
  { The final run of selected axes gives a constant-stride inner loop.
    Carry both compensation terms across block boundaries. }
  Step := Stride[Last];
  Tail := Last;
  Width := 1;
  while (Tail >= 0) and Selected[Tail] do
  begin
    Width := Width * FShape[Tail];
    Dec(Tail);
  end;
  { When only the first selected axis varies outside the trailing run,
    block starts are evenly spaced. Otherwise use the coordinate cursor. }
  Blocks := N div Width;
  BlockStep := 0;
  if Blocks = FShape[First] then BlockStep := Stride[First];
  NextBase := 0;
  for I := 0 to Groups - 1 do
  begin
    Peak := 0;
    Base := NextBase;
    Advance(NextBase, High(FShape), False);
    Block := Base;
    for J := 0 to Blocks - 1 do
    begin
      if BlockStep <> 0 then Block := Base + J * BlockStep;
      X := LineMagnitude(FValues, Block, Width, Step);
      if X > Peak then Peak := X;
      if BlockStep = 0 then Advance(Block, Tail, True);
    end;
    if Peak = 0 then Continue;
    Scale := 1;
    if Operation < 2 then
    begin
      if Peak > 1e288 then
        while Scale * N > 1 do Scale := Scale * 0.5;
    end
    else if Peak > 1e130 then Scale := IntPower(2, -600)
    else if Peak < 1e-120 then Scale := IntPower(2, 700);

    Total := 0;
    Extra := 0;
    for J := 0 to Blocks - 1 do
    begin
      if BlockStep <> 0 then Block := Base + J * BlockStep;
      for K := 0 to Width - 1 do
        AddTerm(FValues[Block + K * Step] * Scale, Total, Extra);
      if BlockStep = 0 then Advance(Block, Tail, True);
    end;
    X := Total + Extra;
    if Operation <> 0 then
    begin
      X := X / N;
      if Abs(X) > Peak * Scale then
        if X < 0 then X := -Peak * Scale else X := Peak * Scale;
    end;
    if Operation >= 2 then
    begin
      Total := 0;
      Extra := 0;
      Residual := 0;
      Correction := 0;
      for J := 0 to Blocks - 1 do
      begin
        if BlockStep <> 0 then Block := Base + J * BlockStep;
        for K := 0 to Width - 1 do
        begin
          D := FValues[Block + K * Step] * Scale - X;
          AddTerm(D, Residual, Correction);
          AddTerm(D * D, Total, Extra);
        end;
        if BlockStep = 0 then Advance(Block, Tail, True);
      end;
      Residual := Residual + Correction;
      X := ((Total + Extra) - Residual * (Residual / N)) / (N - Ord(Sample));
      if X < 0 then X := 0;
      if Operation >= 4 then X := Sqrt(X) else X := Unscale(X, Scale);
    end;
    Result.FValues[I] := Unscale(X, Scale);
  end;
end;
