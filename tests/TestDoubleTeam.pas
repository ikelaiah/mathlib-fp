unit TestDoubleTeam;

{$mode objfpc}{$H+}{$J-}

interface

uses
  Classes, SysUtils, Math, fpcunit, testregistry, AlgebraLib.DenseMatrices,
  AlgebraLib.DenseKernels;

type
  TDoubleTeamTest = class(TTestCase)
  published
    procedure TestCapacityAndValidation;
    procedure TestRepeatedProducts;
    procedure TestViewsAndAliasing;
    procedure TestCancellationAndBusy;
    procedure TestMultipleFailures;
    procedure TestIdleShutdown;
  end;

implementation

procedure CheckBits(const A, B: IDenseDoubleMatrix);
var
  X, Y: Double;
  I, J: SizeInt;
begin
  for I := 0 to A.Rows - 1 do
    for J := 0 to A.Cols - 1 do
    begin
      X := A[I, J];
      Y := B[I, J];
      if not CompareMem(@X, @Y, SizeOf(Double)) then
        raise Exception.CreateFmt('Wrong element at %d,%d', [I, J]);
    end;
end;

function Matrix(M, N: SizeInt): IDenseDoubleMatrix;
var
  I, J: SizeInt;
begin
  Result := TDenseDoubleMatrix.Zeros(M, N);
  for I := 0 to M - 1 do
    for J := 0 to N - 1 do Result[I, J] := (I - J + 2) / 17;
end;

procedure TDoubleTeamTest.TestCapacityAndValidation;
var
  A, B, C, Save: IDenseDoubleMatrix;
  T: TDenseDoubleTeam;
  I: Integer;
begin
  for I in [0, 65] do
    try
      TDenseDoubleTeam.Create(I).Free;
      Fail('accepted invalid worker count');
    except on EDenseMatrixError do ; end;
  A := Matrix(80, 64);
  B := Matrix(64, 64);
  C := Matrix(80, 64);
  Save := C.Clone;
  T := TDenseDoubleTeam.Create(4);
  try
    AssertEquals(4, T.WorkerCount);
    AssertFalse(T.Cancel);
    try
      T.MultiplyInto(B, A, C);
      Fail('invalid shape');
    except on EDenseMatrixError do ; end;
    try
      T.MultiplyInto(A, B, C, 0);
      Fail('zero block size');
    except on EDenseMatrixError do ; end;
    B[63, 63] := NaN;
    try
      T.MultiplyInto(A, B, C);
      Fail('nonfinite input');
    except on EDenseMatrixError do ; end;
    CheckBits(Save, C);
    B[63, 63] := 1;
    T.MultiplyInto(A, B, C);
    MultiplyInto(A, B, Save);
    CheckBits(Save, C);
  finally
    T.Free;
  end;
end;

procedure TDoubleTeamTest.TestRepeatedProducts;
const
  Modes: array[0..3] of TFPURoundingMode = (rmUp, rmDown, rmTruncate, rmNearest);
  Sizes: array[0..3] of Integer = (127, 3, 64, 0);
var
  T: TDenseDoubleTeam;
  I, M: Integer;
  A, B, C, Ref: IDenseDoubleMatrix;
  Saved: TFPURoundingMode;
begin
  Saved := GetRoundMode;
  T := TDenseDoubleTeam.Create(8);
  try
    B := Matrix(129, 65);
    for I := 0 to 15 do
    begin
      M := Sizes[I mod 4];
      A := Matrix(M, 129);
      C := TDenseDoubleMatrix.Zeros(M, 65);
      Ref := C.Clone;
      SetRoundMode(Modes[I div 4]);
      MultiplyBlockedInto(A, B, Ref);
      T.MultiplyInto(A, B, C);
      CheckBits(Ref, C);
      AssertTrue(GetRoundMode = Modes[I div 4]);
    end;
    C := Matrix(10, 5);
    T.MultiplyInto(Matrix(10, 0), Matrix(0, 5), C);
    CheckBits(TDenseDoubleMatrix.Zeros(10, 5), C);
  finally
    SetRoundMode(Saved);
    T.Free;
  end;
end;

procedure TDoubleTeamTest.TestViewsAndAliasing;
var
  T: TDenseDoubleTeam;
  A, B, C, Ref: IDenseDoubleMatrix;
begin
  T := TDenseDoubleTeam.Create(4);
  try
    A := Matrix(99, 101).View(1, 1, 96, 96);
    C := A.View(0, 1, 96, 95);
    B := Matrix(96, 95);
    Ref := TDenseDoubleMatrix.Zeros(96, 95);
    MultiplyBlockedInto(A, B, Ref, 7);
    T.MultiplyInto(A, B, C, 7);
    CheckBits(Ref, C);
    MultiplyBlockedInto(A, B, Ref);
    T.MultiplyInto(A, B, B);
    CheckBits(Ref, B);
  finally
    T.Free;
  end;
end;

{ Intercept a worker's first arithmetic read, after input validation on
  the owner thread. No sleeps or scheduler-dependent cancellation race. }
type
  TProbe = class(TInterfacedObject, IDenseDoubleMatrix)
    Owner: TThreadID;
    Team: TDenseDoubleTeam;
    Busy, Accepted, Duplicate: Boolean;
    Faults: Boolean;
    Seen: LongInt;
    function GetRows: SizeInt;
    function GetCols: SizeInt;
    function GetValue(const Row, Col: SizeInt): Double;
    procedure SetValue(const Row, Col: SizeInt; const Value: Double);
    function GetIsContiguous: Boolean;
    function GetDataPointer: Pointer;
    function GetStorageIdentity: Pointer;
    function Clone: IDenseDoubleMatrix;
    function View(const R, C, M, N: SizeInt): IDenseDoubleMatrix;
    function RowView(const R: SizeInt): IDenseDoubleMatrix;
    function ColumnView(const C: SizeInt): IDenseDoubleMatrix;
    function DiagonalView(const D: SizeInt): IDenseDoubleMatrix;
  end;

function TProbe.GetRows: SizeInt; begin Result := 96; end;
function TProbe.GetCols: SizeInt; begin Result := 96; end;
function TProbe.GetIsContiguous: Boolean; begin Result := False; end;
function TProbe.GetDataPointer: Pointer; begin Result := nil; end;
function TProbe.GetStorageIdentity: Pointer; begin Result := Self; end;
function TProbe.Clone: IDenseDoubleMatrix; begin Result := nil; end;
function TProbe.View(const R,C,M,N: SizeInt): IDenseDoubleMatrix; begin Result := nil; end;
function TProbe.RowView(const R: SizeInt): IDenseDoubleMatrix; begin Result := nil; end;
function TProbe.ColumnView(const C: SizeInt): IDenseDoubleMatrix; begin Result := nil; end;
function TProbe.DiagonalView(const D: SizeInt): IDenseDoubleMatrix; begin Result := nil; end;
procedure TProbe.SetValue(const Row, Col: SizeInt; const Value: Double);
begin
  raise Exception.Create('read-only input');
end;

function TProbe.GetValue(const Row, Col: SizeInt): Double;
begin
  Result := 1;
  if GetCurrentThreadID = Owner then Exit;
  if Faults then
  begin
    InterlockedIncrement(Seen);
    raise Exception.CreateFmt('worker row %d', [Row]);
  end;
  if InterlockedCompareExchange(Seen, 1, 0) <> 0 then Exit;
  Accepted := Team.Cancel;
  Duplicate := Team.Cancel;
  try
    Team.MultiplyInto(nil, nil, nil);
  except
    on E: EDenseMatrixError do Busy := Pos('already in use', E.Message) > 0;
  end;
end;

procedure ExerciseFailure(Test: TTestCase; Faults: Boolean);
var
  T: TDenseDoubleTeam;
  P: TProbe;
  A, B, Save, Ref: IDenseDoubleMatrix;
begin
  P := TProbe.Create;
  A := P;
  B := Matrix(96, 96);
  Save := B.Clone;
  T := TDenseDoubleTeam.Create(4);
  try
    P.Owner := GetCurrentThreadID;
    P.Team := T;
    P.Faults := Faults;
    try
      T.MultiplyInto(A, B, B, 7);
      Test.Fail('expected failure');
    except
      on E: Exception do
        if Faults then Test.AssertEquals('worker row 24', E.Message)
        else if not (E is EDenseMultiplyCancelled) then raise;
    end;
    if Faults then Test.AssertEquals(3, P.Seen)
    else Test.AssertTrue(P.Accepted and P.Busy and not P.Duplicate);
    CheckBits(Save, B);
    Test.AssertFalse(T.Cancel);
    Ref := B.Clone;
    MultiplyInto(Save, Save, Ref);
    T.MultiplyInto(Save, Save, B);
    CheckBits(Ref, B);
  finally
    T.Free;
  end;
end;

procedure TDoubleTeamTest.TestCancellationAndBusy;
begin
  ExerciseFailure(Self, False);
end;

procedure TDoubleTeamTest.TestMultipleFailures;
begin
  ExerciseFailure(Self, True);
end;

procedure TDoubleTeamTest.TestIdleShutdown;
var
  T: TDenseDoubleTeam;
  I: Integer;
  A: IDenseDoubleMatrix;
begin
  A := Matrix(4, 4);
  for I := 1 to 20 do
  begin
    T := TDenseDoubleTeam.Create(1 + I mod 4);
    try
      AssertFalse(T.Cancel);
      if Odd(I) then T.MultiplyInto(A, A, A);
    finally
      T.Free;
    end;
  end;
end;

initialization
  RegisterTest(TDoubleTeamTest);
end.
