{ Extra checks and paired timings for the optional Phase 1 build. }
{$if defined(MFP_DENSE_SSE2) or defined(MFP_DENSE_AVX2)}{$fatal Keep the blocked Pascal control portable}{$endif}

procedure CheckDispatch;
const
  State = $1c000000;
var
  Bit: Integer;
  A, B, C, Ref: TMatrix;
begin
  if not SupportsQuad(7, State, 32, 6) or SupportsQuad(6, State, 32, 6)
    or SupportsQuad(7, State, 0, 6) or SupportsQuad(7, State, 32, 2)
    or SupportsQuad(7, State, 32, 4) then
    raise Exception.Create('Incorrect CPUID or XCR0 gate');
  for Bit := 26 to 28 do
    if SupportsQuad(7, State xor (1 shl Bit), 32, 6) then
      raise Exception.Create('Missing state prerequisite accepted');

  A := TDenseDoubleMatrix.Zeros(3, 5);
  B := TDenseDoubleMatrix.Zeros(5, 7);
  C := TDenseDoubleMatrix.Zeros(3, 7);
  Ref := TDenseDoubleMatrix.Zeros(3, 7);
  Fill(A, B);
  MultiplyInto(A, B, Ref);
  ForceFallback := True;
  Product(AVX2, A, B, C);
  if UsedQuad then raise Exception.Create('Forced fallback issued AVX2');
  EqualBits(Ref, C, 'forced fallback');
  ForceFallback := False;
  Product(AVX2, A, B, C);
  if UsedQuad <> QuadAvailable then raise Exception.Create('Wrong dispatch');
  EqualBits(Ref, C, 'native dispatch');
  WriteLn('PASS CPU and OS gates, forced fallback, native AVX2=', UsedQuad);
end;

procedure Measure(M, K, N, Run: Integer);
var
  A, B, C, Ref: TMatrix;
  Sample, Slot: Integer;
  Path: TPath;
  Start, Stop, Setup: Int64;
  Times: array[TPath] of Double;
begin
  Start := Tick;
  A := TDenseDoubleMatrix.Zeros(M, K);
  B := TDenseDoubleMatrix.Zeros(K, N);
  C := TDenseDoubleMatrix.Zeros(M, N);
  Fill(A, B);
  Setup := Tick - Start;
  Ref := TDenseDoubleMatrix.Zeros(M, N);
  MultiplyInto(A, B, Ref);
  for Sample := 0 to 7 do
  begin
    for Slot := 0 to Ord(High(TPath)) do
    begin
      Path := TPath((Slot + Sample + Run) mod (Ord(High(TPath)) + 1));
      FillChar(C.DataPointer^, M * N * SizeOf(Double), $FF);
      Start := Tick;
      Product(Path, A, B, C);
      Stop := Tick;
      if (Path = AVX2) <> UsedQuad then raise Exception.Create('Unexpected path');
      if Stop <= Start then raise Exception.Create('Unresolved measurement');
      Times[Path] := (Stop - Start) * 1000.0 / Frequency;
      EqualBits(Ref, C, 'measurement ' + IntToStr(Ord(Path)));
    end;
    Write('AVX,', Run, ',', M, 'x', K, 'x', N, ',', Sample, ',',
      (Setup * 1000.0 / Frequency):0:6);
    for Path := Low(Path) to High(Path) do Write(',', Times[Path]:0:6);
    WriteLn;
  end;

  for Path := Low(Path) to High(Path) do
  begin
    BeginAllocationCount(True);
    try
      Product(Path, A, B, C);
    finally
      EndAllocationCount;
    end;
    EqualBits(Ref, C, 'allocations');
    if (AllocationCalls <> 0) or (PeakExtraBytes <> 0) then
      raise Exception.CreateFmt('Path %d allocated %d times', [Ord(Path), AllocationCalls]);
  end;
  WriteLn('PASS ', M, 'x', K, 'x', N, ' zero allocations on all four paths');
end;
