unit SimdDoublePrototype;

{ Benchmark only. SSE2 is part of the x86-64 baseline. }
{$mode objfpc}{$H+}{$J-}
{$ifndef CPUX86_64}{$fatal This experiment requires x86-64}{$endif}
{$asmmode intel}

{$ifdef MFP_DENSE_AVX2}{$define MFP_STUDY_AVX2}{$endif}

interface

uses AlgebraLib.DenseMatrices;

type
  TPath = (Blocked, Scalar, SSE2{$ifdef MFP_STUDY_AVX2}, AVX2{$endif});
  TMatrix = IDenseDoubleMatrix;

{$ifdef MFP_STUDY_AVX2}
function SupportsQuad(MaxLeaf, State, Features, XCR0: LongWord): Boolean;
function QuadAvailable: Boolean;
var
  ForceFallback, UsedQuad: Boolean;
{$endif}

procedure Product(Path: TPath; const A, B, C: TMatrix);
{ Timing entry for validated, nonempty contiguous operands and a disjoint
  destination. Product handles empty shapes before the assembly loop. }
procedure Kernel(Path: TPath; A, B, C: PDouble; M, K, N: SizeInt;
  LoadControl: Boolean = False);

implementation

uses Math, AlgebraLib.DenseKernels;

{$i ../src/AlgebraLib.DenseSSE2.inc}

{$ifdef MFP_STUDY_AVX2}
{$i ../src/AlgebraLib.DenseAVX2.inc}
var
  HasQuad: Boolean;

function QuadAvailable: Boolean;
begin
  Result := HasQuad and not ForceFallback;
end;
{$endif}

procedure Accumulate(Value: Double; var Sum, Correction: Double); inline;
var
  Updated: Double;
begin
  Updated := Sum + Value;
  if Abs(Sum) >= Abs(Value) then
    Correction := Correction + ((Sum - Updated) + Value)
  else
    Correction := Correction + ((Value - Updated) + Sum);
  Sum := Updated;
end;

procedure ScalarPair(var P: TPair);
var
  A, B: PDouble;
  S0, S1, C0, C1: Double;
  I: SizeInt;
begin
  A := P.Left;
  B := P.Right;
  S0 := 0; S1 := 0;
  C0 := 0; C1 := 0;
  for I := 1 to P.Count do
  begin
    Accumulate(A^ * B[0], S0, C0);
    Accumulate(A^ * B[1], S1, C1);
    Inc(A);
    B := PDouble(PByte(B) + P.StrideBytes);
  end;
  P.Dest[0] := S0 + C0;
  P.Dest[1] := S1 + C1;
end;

{ Diagnostic only. Same loads and traversal without compensation. }
procedure LoadPair(var P: TPair); assembler; nostackframe;
asm
  {$ifdef windows}
  mov r10, rcx
  {$else}
  mov r10, rdi
  {$endif}
  mov rax, [r10]
  mov rdx, [r10+8]
  mov r8, [r10+24]
  mov r9, [r10+32]
  xorpd xmm0, xmm0
@next:
  movsd xmm2, [rax]
  unpcklpd xmm2, xmm2
  movupd xmm3, [rdx]
  mulpd xmm2, xmm3
  addpd xmm0, xmm2
  add rax, 8
  add rdx, r8
  dec r9
  jnz @next
  mov rax, [r10+16]
  movupd [rax], xmm0
end;

procedure Kernel(Path: TPath; A, B, C: PDouble; M, K, N: SizeInt;
  LoadControl: Boolean);
var
  I, J, L: SizeInt;
  S, Error: Double;
  P: TPair;
begin
  Assert((Path <> Blocked) and (M > 0) and (K > 0) and (N > 0));
  {$ifdef MFP_STUDY_AVX2}
  if (Path = AVX2) and not QuadAvailable then Path := SSE2;
  {$endif}
  P.Count := K;
  P.StrideBytes := N * SizeOf(Double);
  for I := 0 to M - 1 do
  begin
    P.Left := A;
    J := 0;
    {$ifdef MFP_STUDY_AVX2}
    if Path = AVX2 then
      while J + 3 < N do
      begin
        P.Right := @B[J];
        P.Dest := @C[J];
        VectorQuad(P);
        UsedQuad := True;
        Inc(J, 4);
      end;
    {$endif}
    while J + 1 < N do
    begin
      P.Right := @B[J];
      P.Dest := @C[J];
      if LoadControl then LoadPair(P)
      else if Path = Scalar then ScalarPair(P)
      else VectorPair(P);
      Inc(J, 2);
    end;
    if J < N then
    begin
      S := 0;
      Error := 0;
      for L := 0 to K - 1 do
        Accumulate(A[L] * B[L * N + J], S, Error);
      C[J] := S + Error;
    end;
    Inc(A, K);
    Inc(C, N);
  end;
end;

procedure CheckFinite(const A: TMatrix);
var
  I, J: SizeInt;
begin
  for I := 0 to A.Rows - 1 do
    for J := 0 to A.Cols - 1 do
      if IsNan(A[I, J]) or IsInfinite(A[I, J]) then
        raise EDenseMatrixError.Create('Nonfinite input');
end;

procedure Product(Path: TPath; const A, B, C: TMatrix);
begin
  {$ifdef MFP_STUDY_AVX2}
  UsedQuad := False;
  {$endif}
  { Delegate exceptional layouts and overlap to the production wrapper.
    Match its full finite scans on the measured path. }
  if (Path = Blocked) or (A = nil) or (B = nil) or (C = nil) or
     (A.Cols <> B.Rows) or (C.Rows <> A.Rows) or (C.Cols <> B.Cols) or
     (A.DataPointer = nil) or (B.DataPointer = nil) or (C.DataPointer = nil) or
     (C.StorageIdentity = A.StorageIdentity) or
     (C.StorageIdentity = B.StorageIdentity) then
  begin
    MultiplyBlockedInto(A, B, C);
    Exit;
  end;
  CheckFinite(A);
  CheckFinite(B);
  Kernel(Path, A.DataPointer, B.DataPointer, C.DataPointer, A.Rows, A.Cols, B.Cols);
end;

{$ifdef MFP_STUDY_AVX2}
initialization
  HasQuad := DetectQuad;
{$endif}
end.
