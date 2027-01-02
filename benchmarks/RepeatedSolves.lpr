program RepeatedSolves;

{$mode objfpc}{$H+}{$J-}

uses
  {$ifdef windows}Windows,{$else}BaseUnix, Linux,{$endif}
  SysUtils, Math, AlgebraLib.DenseMatrices, AlgebraLib.DenseKernels,
  ControlSolvers, AlgebraLib.DenseSolvers, BenchmarkAllocations;

type
  TMatrix = IDenseDoubleMatrix;
  TPhase = (FactorOnly, FirstResult, Retained, Batch, Refactor);
  TSamples = array[1..5] of Double;
const
  Phases: array[TPhase] of string = ('factor', 'first', 'retained', 'batch', 'refactor');
  Methods: array[Boolean] of string = ('LU', 'Cholesky');
  Versions: array[Boolean] of string = ('control', 'trial');
var
  Run: Integer;

{$i SimdDoubleCommon.inc}

procedure Check(const A, B, X, Known: TMatrix; var Residual, Error: Double);
var
  I, J, K: SizeInt;
  ANorm, BNorm, XNorm, RNorm, SA, SB, SX, SR, Dot: Double;
begin
  ANorm := 0; BNorm := 0; XNorm := 0; RNorm := 0;
  for I := 0 to A.Rows - 1 do
  begin
    SA := 0; SB := 0; SX := 0; SR := 0;
    for K := 0 to A.Cols - 1 do SA := SA + Abs(A[I,K]);
    for J := 0 to X.Cols - 1 do
    begin
      Dot := 0;
      for K := 0 to A.Cols - 1 do Dot := Dot + A[I,K] * X[K,J];
      if IsNan(Dot) or IsInfinite(Dot) then raise Exception.Create('Non-finite product');
      SB := SB + Abs(B[I,J]);
      SX := SX + Abs(X[I,J]);
      SR := SR + Abs(Dot - B[I,J]);
      Error := Max(Error, Abs(X[I,J] - Known[I,J]));
    end;
    ANorm := Max(ANorm, SA); BNorm := Max(BNorm, SB);
    XNorm := Max(XNorm, SX); RNorm := Max(RNorm, SR);
  end;
  Residual := Max(Residual, RNorm / (ANorm * XNorm + BNorm));
  if Residual > 1E-12 then raise Exception.Create('Scaled residual exceeded');
end;

procedure Report(const Method: string; N, Width: Integer; const Phase, Version: string;
  Calls, Peak: QWord; Residual, Error: Double; const Samples: TSamples);
var
  I: Integer;
begin
  Write(Run, ',', Method, ',', N, ',', Width, ',', Phase, ',', Version,
    ',', Calls, ',', Peak, ',', FloatToStr(Residual), ',', FloatToStr(Error));
  for I := Low(Samples) to High(Samples) do Write(',', Samples[I]:0:4);
  WriteLn;
end;

procedure Study(N, Width: Integer; SPD: Boolean);
var
  A, X, Y: TMatrix;
  B, Known: array[0..1] of TMatrix;
  LU: IDenseDoubleLU;
  Chol: IDenseDoubleCholesky;
  OldLU: ControlSolvers.IDenseDoubleLU;
  OldChol: ControlSolvers.IDenseDoubleCholesky;
  Samples: array[Boolean] of TSamples;
  Phase: TPhase;
  Trial: Boolean;
  I, J, Row, P, Sample, Turn, Reps: Integer;
  Start: Int64;
  Residual, Error: Double;

  procedure Factor;
  begin
    if Trial then
    begin
      if SPD then Chol := AlgebraLib.DenseSolvers.FactorCholesky(A)
      else LU := AlgebraLib.DenseSolvers.FactorLU(A);
    end
    else if SPD then OldChol := ControlSolvers.FactorCholesky(A)
    else OldLU := ControlSolvers.FactorLU(A);
  end;

  procedure ReleaseFactor;
  begin
    LU := nil; Chol := nil; OldLU := nil; OldChol := nil;
  end;

  function Apply(const RHS: TMatrix): TMatrix;
  begin
    if Trial then
    begin
      if SPD then Result := Chol.Solve(RHS) else Result := LU.Solve(RHS);
    end
    else if SPD then Result := OldChol.Solve(RHS) else Result := OldLU.Solve(RHS);
  end;

  procedure Execute;
  var
    L: Integer;
    Answer: TMatrix;
  begin
    if Phase in [FactorOnly, FirstResult, Batch] then Factor;
    if Phase <> FactorOnly then
      for L := 0 to 7 do
      begin
        if Phase = Refactor then Factor;
        Answer := Apply(B[L mod 2]);
        Answer := nil;
        if Phase = Refactor then ReleaseFactor;
        if Phase = FirstResult then Break;
      end;
    if Phase <> Retained then ReleaseFactor;
  end;

begin
  A := TDenseDoubleMatrix.Zeros(N, N);
  for I := 0 to N - 1 do
  begin
    Row := I;
    if not SPD then Row := (I + 1) mod N;
    for J := 0 to N - 1 do
      if Row = J then A[I,J] := 3 + Row / N
      else A[I,J] := ((Row + J) mod 9 - 4) / (4 * N);
  end;
  Residual := 0; Error := 0;
  for Trial := False to True do Factor;
  for P := 0 to 1 do
  begin
    Known[P] := TDenseDoubleMatrix.Zeros(N, Width);
    B[P] := TDenseDoubleMatrix.Zeros(N, Width);
    for I := 0 to N - 1 do
      for J := 0 to Width - 1 do
        Known[P][I,J] := ((I * 3 + J * 7 + P) mod 29 - 14) / 13;
    MultiplyInto(A, Known[P], B[P]);
    Trial := False; X := Apply(B[P]);
    Trial := True; Y := Apply(B[P]);
    EqualBits(X, Y, Methods[SPD]);
    Check(A, B[P], Y, Known[P], Residual, Error);
    if Error > 1E-10 then raise Exception.Create('Forward error exceeded');
  end;
  ReleaseFactor;
  for Phase := Low(TPhase) to High(TPhase) do
  begin
    if Phase = Retained then
      for Trial := False to True do Factor;
    Reps := 1;
    if N = 32 then Reps := 8;
    if Phase = Retained then Reps := Reps * 8;
    if Phase = Refactor then Reps := 1;
    for Sample := 1 to 5 do
      for Turn := 0 to 1 do
      begin
        Trial := Odd(Run + Sample + Turn);
        Start := Tick;
        for I := 1 to Reps do Execute;
        Samples[Trial][Sample] := (Tick - Start) * 1E6 / Frequency / Reps;
      end;
    for Trial := False to True do
    begin
      BeginAllocationCount(True);
      try
        Execute;
      finally
        EndAllocationCount;
      end;
      Report(Methods[SPD], N, Width, Phases[Phase], Versions[Trial],
        AllocationCalls, PeakExtraBytes, Residual, Error, Samples[Trial]);
    end;
    ReleaseFactor;
  end;
end;

procedure Sensitivity(SPD: Boolean; Exponent: Integer);
var
  A, B, Known, X, Y: TMatrix;
  Residual, Error, Delta: Double;
  Empty: TSamples;
begin
  Delta := IntPower(2.0, -Exponent);
  A := TDenseDoubleMatrix.FromValues(2, 2, [1.0, 1.0, 1.0, 1.0 + Delta]);
  Known := TDenseDoubleMatrix.FromValues(2, 1, [1/3, 2/3]);
  B := TDenseDoubleMatrix.FromValues(2, 1, [1.0, 1.0 + Delta * (2/3)]);
  if SPD then
  begin
    X := ControlSolvers.FactorCholesky(A).Solve(B);
    Y := AlgebraLib.DenseSolvers.FactorCholesky(A).Solve(B);
  end
  else
  begin
    X := ControlSolvers.FactorLU(A).Solve(B);
    Y := AlgebraLib.DenseSolvers.FactorLU(A).Solve(B);
  end;
  EqualBits(X, Y, 'sensitivity');
  Residual := 0; Error := 0;
  Check(A, B, Y, Known, Residual, Error);
  FillChar(Empty, SizeOf(Empty), 0);
  Report(Methods[SPD], 2, 1, 'delta-2^-'+IntToStr(Exponent), 'both',
    0, 0, Residual, Error, Empty);
end;

procedure Rectangular(M, K, N: Integer);
var
  A, B, C, Ref: TMatrix;
  I, J: Integer;
  Start: Int64;
  Samples: TSamples;
begin
  A := TDenseDoubleMatrix.Zeros(M, K);
  B := TDenseDoubleMatrix.Zeros(K, N);
  C := TDenseDoubleMatrix.Zeros(M, N);
  Ref := TDenseDoubleMatrix.Zeros(M, N);
  Fill(A, B);
  MultiplyInto(A, B, Ref);
  for I := 1 to 5 do
  begin
    Start := Tick;
    for J := 1 to 10 do MultiplyBlockedInto(A, B, C);
    Samples[I] := (Tick - Start) * 1E5 / Frequency;
    EqualBits(Ref, C, 'rectangular product');
  end;
  BeginAllocationCount(True);
  try
    MultiplyBlockedInto(A, B, C);
  finally
    EndAllocationCount;
  end;
  Report('product', M, N, 'inner-'+IntToStr(K), 'both',
    AllocationCalls, PeakExtraBytes, 0, 0, Samples);
end;

var
  SPD: Boolean;
  N, Width: Integer;
begin
  DefaultFormatSettings.DecimalSeparator := '.';
  Run := StrToInt(ParamStr(1));
  {$ifdef windows}
  if not QueryPerformanceFrequency(Frequency) then raise Exception.Create('No clock');
  {$else}
  Frequency := 1000000000;
  {$endif}
  for SPD := False to True do
  begin
    for N in [32, 96] do
      for Width in [1, 8] do Study(N, Width, SPD);
    for N in [8, 24, 40] do Sensitivity(SPD, N);
  end;
  Rectangular(192, 65, 16);
  Rectangular(16, 65, 192);
end.
