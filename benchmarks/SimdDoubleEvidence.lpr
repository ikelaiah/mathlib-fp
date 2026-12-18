program SimdDoubleEvidence;

{$mode objfpc}{$H+}{$J-}

uses
  {$ifdef windows}Windows,{$else}BaseUnix, Linux,{$endif}
  SysUtils, Math, AlgebraLib.DenseMatrices, AlgebraLib.DenseKernels,
  SimdDoublePrototype;

type
  TMeasurement = (BlockedCall, ScalarCall, VectorCall, ScalarCore, VectorCore,
    LoadControl);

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

procedure CheckCase(const A, B, C: TMatrix);
var
  Ref: TMatrix;
  Path: TPath;
begin
  Ref := TDenseDoubleMatrix.Zeros(A.Rows, B.Cols);
  MultiplyInto(A, B, Ref);
  for Path := Blocked to SSE2 do
  begin
    if (C.Rows > 0) and (C.Cols > 0) then C[0, 0] := NaN;
    Product(Path, A, B, C);
    EqualBits(Ref, C, 'case ' + IntToStr(Ord(Path)));
  end;
end;

procedure CheckInvalid(Path: TPath; const A, B, C: TMatrix);
begin
  C[0, 0] := 42;
  try
    Product(Path, A, B, C);
    raise Exception.Create('Expected validation failure');
  except
    on EDenseMatrixError do
      if C[0, 0] <> 42 then raise Exception.Create('Validation wrote output');
  end;
end;

procedure SelfTest;
const
  Sizes: array[0..7] of Integer = (0, 1, 2, 3, 31, 32, 33, 65);
var
  A, B, C, Ref: TMatrix;
  N, K, I: Integer;
  Path: TPath;
  Saved: TFPURoundingMode;
  Mode: TFPURoundingMode;
  Mask: TFPUExceptionMask;
begin
  for N in Sizes do
    for K in Sizes do
    begin
      A := TDenseDoubleMatrix.Zeros(3, K);
      B := TDenseDoubleMatrix.Zeros(K, N);
      Fill(A, B);
      CheckCase(A, B, TDenseDoubleMatrix.Zeros(3, N));
    end;

  { Offset by an odd number of doubles. Each lane needs a different
    compensation decision, including cancellation across a block edge. }
  A := TDenseDoubleMatrix.Zeros(2, 33).RowView(1);
  B := TDenseDoubleMatrix.Zeros(34, 3).View(1, 0, 33, 3);
  C := TDenseDoubleMatrix.Zeros(2, 3).RowView(1);
  for I := 0 to 32 do A[0, I] := 1;
  B[0, 0] := 1E100; B[1, 0] := 1; B[32, 0] := -1E100;
  B[0, 1] := 1E-100; B[1, 1] := -1E100; B[32, 1] := 1E100;
  B[0, 2] := -0.0;
  Saved := GetRoundMode;
  try
    for Mode := Low(Mode) to High(Mode) do
    begin
      SetRoundMode(Mode);
      CheckCase(A, B, C);
      if GetRoundMode <> Mode then raise Exception.Create('Rounding changed');
    end;
  finally
    SetRoundMode(Saved);
  end;

  A := TDenseDoubleMatrix.Zeros(3, 5).View(0, 1, 3, 3);
  B := TDenseDoubleMatrix.Zeros(3, 3);
  C := TDenseDoubleMatrix.Zeros(3, 3);
  Fill(A, B);
  CheckCase(A, B, C);
  Mask := GetExceptionMask;
  for Path := Scalar to SSE2 do
  begin
    A := TDenseDoubleMatrix.Zeros(3, 3);
    Fill(A, B);
    Ref := TDenseDoubleMatrix.Zeros(3, 3);
    MultiplyInto(A, B, Ref);
    Product(Path, A, B, A);
    EqualBits(Ref, A, 'alias');
    CheckInvalid(Path, A, B, TDenseDoubleMatrix.Zeros(2, 3));
    A[2, 2] := Infinity;
    CheckInvalid(Path, A, B, C);
    A[2, 2] := NaN;
    CheckInvalid(Path, A, B, C);
    if not (exOverflow in Mask) then
    begin
      A[2, 2] := 1E300;
      B[2, 1] := 1E300;
      try
        Product(Path, A, B, C);
        raise Exception.Create('Expected overflow');
      except
        on EMathError do ClearExceptions;
      end;
      if GetExceptionMask <> Mask then raise Exception.Create('Mask changed');
    end;
  end;
  WriteLn('PASS bitwise parity, tails, views, rounding, alias and validation');
end;

procedure Measure(M, K, N, Run: Integer);
var
  A, B, C, Ref: TMatrix;
  PA, PB, PC: PDouble;
  Sample, Slot: Integer;
  Kind: TMeasurement;
  Start, Stop: Int64;
  Times: array[TMeasurement] of Double;
begin
  A := TDenseDoubleMatrix.Zeros(M, K);
  B := TDenseDoubleMatrix.Zeros(K, N);
  C := TDenseDoubleMatrix.Zeros(M, N);
  Ref := TDenseDoubleMatrix.Zeros(M, N);
  Fill(A, B);
  MultiplyInto(A, B, Ref);
  PA := A.DataPointer;
  PB := B.DataPointer;
  PC := C.DataPointer;
  for Sample := 0 to 7 do
  begin
    for Slot := 0 to Ord(High(Kind)) do
    begin
      Kind := TMeasurement((Slot + Sample + Run) mod (Ord(High(Kind)) + 1));
      FillChar(PC^, M * N * SizeOf(Double), $FF);
      Start := Tick;
      case Kind of
        BlockedCall: Product(Blocked, A, B, C);
        ScalarCall: Product(Scalar, A, B, C);
        VectorCall: Product(SSE2, A, B, C);
        ScalarCore: Kernel(Scalar, PA, PB, PC, M, K, N);
        VectorCore: Kernel(SSE2, PA, PB, PC, M, K, N);
        LoadControl: Kernel(SSE2, PA, PB, PC, M, K, N, True);
      end;
      Stop := Tick;
      Times[Kind] := (Stop - Start) * 1000.0 / Frequency;
      if Kind <> LoadControl then
        EqualBits(Ref, C, 'measurement ' + IntToStr(Ord(Kind)))
      else if IsNan(C[0, 0]) then raise Exception.Create('Missing control output');
    end;
    if Sample = 0 then Continue;
    Write('SIMD,', Run, ',', M, 'x', K, 'x', N, ',', Sample);
    for Kind := Low(Kind) to High(Kind) do Write(',', Times[Kind]:0:6);
    WriteLn;
  end;
end;

var
  Run: Integer;
begin
  {$ifdef windows}
  QueryPerformanceFrequency(Frequency);
  {$else}
  Frequency := 1000000000;
  {$endif}
  SelfTest;
  if ParamCount = 0 then Halt(0);
  Run := StrToInt(ParamStr(1));
  Measure(64, 64, 64, Run);
  Measure(127, 129, 65, Run);
  Measure(256, 256, 256, Run);
  Measure(512, 128, 256, Run);
  Measure(128, 512, 256, Run);
end.
