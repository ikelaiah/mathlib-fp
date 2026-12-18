var
  Frequency: Int64;

function Tick: Int64;
{$ifdef windows}
begin
  QueryPerformanceCounter(Result);
end;
{$else}
var
  T: TTimeSpec;
begin
  if clock_gettime(CLOCK_MONOTONIC, @T) <> 0 then
    raise Exception.Create('clock_gettime failed');
  Result := Int64(T.tv_sec) * 1000000000 + T.tv_nsec;
end;
{$endif}

procedure EqualBits(const Expected, Actual: TMatrix; const Info: string);
var
  I, J: SizeInt;
  X, Y: Double;
begin
  for I := 0 to Expected.Rows - 1 do
    for J := 0 to Expected.Cols - 1 do
    begin
      X := Expected[I, J];
      Y := Actual[I, J];
      if IsNan(X) or IsInfinite(X) or not CompareMem(@X, @Y, SizeOf(X)) then
        raise Exception.CreateFmt('%s [%d,%d] %s <> %s', [Info, I, J,
          IntToHex(PQWord(@X)^, 16), IntToHex(PQWord(@Y)^, 16)]);
    end;
end;

procedure Fill(const A, B: TMatrix);
var
  I, J: SizeInt;
begin
  for I := 0 to A.Rows - 1 do
    for J := 0 to A.Cols - 1 do
      A[I, J] := Sin((I + 1) * 0.01 + (J + 1) * 0.03);
  for I := 0 to B.Rows - 1 do
    for J := 0 to B.Cols - 1 do
      B[I, J] := Cos((I + 1) * 0.02 - (J + 1) * 0.01);
end;
