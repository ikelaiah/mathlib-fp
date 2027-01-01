program VectorChecks;

{$mode objfpc}{$H+}{$J-}

uses
  SysUtils, Math, AlgebraLib.VectorKernels, VectorPrototype, BenchmarkAllocations;

const
  PositiveInf = QWord($7ff0000000000000);
  NegativeInf = QWord($fff0000000000000);
  QuietNaN = QWord($7ff8000000000001);
  SignalNaN = QWord($7ff0000000000001);
  NegativeZero = QWord($8000000000000000);
  Invalid: array[0..3] of QWord = (PositiveInf, NegativeInf, QuietNaN, SignalNaN);
  Domain: array[TTransform] of QWord =
    ($40f0000000000001, $40862e42fefa39f0, 0, QWord($bff0000000000000));

procedure Require(OK: Boolean; const Info: string);
begin
  if not OK then raise Exception.Create(Info);
end;

procedure Put(var X: Double; Bits: QWord);
begin
  Move(Bits, X, SizeOf(X));
end;

procedure Same(const A, B: TRealVector; const Info: string);
begin
  Require(Length(A) = Length(B), Info + ' length');
  if Length(A) > 0 then
    Require(CompareMem(@A[0], @B[0], Length(A)*SizeOf(Double)), Info + ' bits');
end;

procedure CheckFailure(Scan: TScan; const Gain: Double; const X, Y: TRealVector;
  var D: TRealVector);
var
  Saved, Shared: TRealVector;
  Expected, Actual: string;
begin
  Shared := D;
  Saved := Copy(D);
  Expected := '';
  try
    TVectorKit.AxpyInto(Gain, X, Y, D);
  except
    on E: Exception do Expected := E.ClassName + ' ' + E.Message;
  end;
  Require(Expected <> '', 'missing baseline failure');
  Same(D, Saved, 'baseline on failure');
  Actual := '';
  try
    Calibrate(Scan, Gain, X, Y, D);
  except
    on E: Exception do Actual := E.ClassName + ' ' + E.Message;
  end;
  Require(Actual = Expected, 'error order or class changed');
  Same(D, Saved, 'candidate on failure');
  Require(Pointer(D) = Pointer(Shared), 'failure replaced storage');
end;

procedure CheckCalibration(Scan: TScan; N: Integer);
var
  I: Integer;
  X, Y, D, Shared, Ref, A: TRealVector;
  Gain: Double;
  Bits: QWord;
begin
  SetLength(X, N);
  SetLength(Y, N);
  for I := 0 to N - 1 do
  begin
    X[I] := (I mod 17 - 8) / 16.0;
    Y[I] := (I mod 71 - 35) / 32.0;
  end;
  if N > 2 then
  begin
    Put(X[0], NegativeZero);
    Put(Y[0], NegativeZero);
  end;
  TVectorKit.AxpyInto(1.5, X, Y, Ref);
  D := TRealVector.Create(31, 32);
  Shared := D;
  Calibrate(Scan, 1.5, X, Y, D);
  Same(D, Ref, 'resize');
  Same(Shared, TRealVector.Create(31, 32), 'detachment');
  A := Copy(X);
  Shared := A;
  BeginAllocationCount;
  try
    Calibrate(Scan, 1.5, A, Y, A);
  finally
    EndAllocationCount;
  end;
  Require(AllocationCalls = 0, 'in-place allocation');
  Same(A, Ref, 'alias X');
  Same(Shared, Ref, 'shared X');
  A := Copy(Y);
  Calibrate(Scan, 1.5, X, A, A);
  Same(A, Ref, 'alias Y');
  A := Copy(X);
  TVectorKit.AxpyInto(1.5, X, X, Ref);
  Calibrate(Scan, 1.5, A, A, A);
  Same(A, Ref, 'alias all');
  Gain := Infinity;
  CheckFailure(Scan, Gain, X, Y, D);
  if N = 0 then Exit;
  Put(X[N-1], 1);
  TVectorKit.AxpyInto(1.5, X, Y, Ref);
  Calibrate(Scan, 1.5, X, Y, D);
  Same(D, Ref, 'subnormal');
  for Bits in Invalid do
  begin
    Put(Y[N-1], Bits);
    CheckFailure(Scan, 1.5, X, Y, D);
    CheckFailure(Scan, Gain, X, Y, Y);
    Y[N-1] := 1;
    Put(X[N-1], Bits);
    CheckFailure(Scan, 1.5, X, Y, X);
    Y[0] := Infinity;
    A := TRealVector.Create(19, 20);
    CheckFailure(Scan, Gain, X, Y, A);
    CheckFailure(Scan, Gain, X, A, D);
    Y[0] := 1;
    X[N-1] := 1;
  end;
end;

procedure Reject(Op: TTransform; const X: TRealVector; var D: TRealVector);
var
  Saved, Shared: TRealVector;
begin
  Shared := D;
  Saved := Copy(D);
  try
    TransformInto(Op, X, D);
    raise Exception.Create('transform accepted invalid value');
  except
    on EVectorError do ;
  end;
  Same(D, Saved, 'transform failure');
  Require(Pointer(D) = Pointer(Shared), 'transform failure resized output');
end;

procedure CheckTransform(Op: TTransform; N: Integer);
var
  X, D, Ref, A, Shared: TRealVector;
  I: Integer;
  Bits: QWord;
begin
  SetLength(X, N);
  for I := 0 to N - 1 do X[I] := (I mod 123 + 1) / 128.0;
  Ref := Transform(Op, X);
  Require((N = 0) or (Pointer(X) <> Pointer(Ref)), 'allocating alias');
  D := TRealVector.Create(77, 88);
  Shared := D;
  TransformInto(Op, X, D);
  Same(Shared, TRealVector.Create(77, 88), 'transform resize');
  Same(D, Ref, 'allocated vs reused');
  A := Copy(X);
  Shared := A;
  BeginAllocationCount;
  try
    TransformInto(Op, A, A);
    TransformInto(Op, X, D);
  finally
    EndAllocationCount;
  end;
  Require(AllocationCalls = 0, 'transform reuse allocated');
  Same(Shared, Ref, 'transform alias');
  Same(A, Ref, 'transform in-place');
  if N = 0 then Exit;
  for Bits in Invalid do
  begin
    Put(X[N-1], Bits);
    Reject(Op, X, D);
    Reject(Op, X, X);
  end;
  Put(X[N-1], Domain[Op]);
  D := TRealVector.Create(51, 52);
  Reject(Op, X, D);
  Reject(Op, X, X);
  if Op = Logarithm then
  begin
    X[N-1] := -1;
    Reject(Op, X, D);
    Put(X[N-1], NegativeZero);
    Reject(Op, X, X);
  end;
end;

procedure CheckReport;
var
  X, Offset, Power, Output: TRealVector;
begin
  { Calibrate positive powers, then report their natural logs. If the
    channel contains zero, reject it and keep the previous report. }
  X := TRealVector.Create(1, 2, 4);
  Offset := TRealVector.Create(-0.5, -1, -2);
  Calibrate(Resumed, 1.5, X, Offset, Power);
  TransformInto(Logarithm, Power, Output);
  Same(Output, TRealVector.Create(0, System.Ln(2.0), System.Ln(4.0)), 'power report');
  Offset[2] := -6;
  Calibrate(Resumed, 1.5, X, Offset, Power);
  Reject(Logarithm, Power, Output);
end;

procedure Samples;
var
  X, D: TRealVector;
  Op: Integer;
  Bits: QWord;
begin
  SetLength(X, 1);
  while not EOF do
  begin
    ReadLn(Op, Bits);
    Put(X[0], Bits);
    if Op = 4 then
    begin
      SetLength(D, 1);
      D[0] := System.Sin(X[0]);
    end
    else D := Transform(TTransform(Op), X);
    Move(D[0], Bits, SizeOf(Bits));
    WriteLn(Bits);
  end;
end;

const
  Lengths: array[0..6] of Integer = (0, 1, 3, 1023, 1024, 65536, 1048576);
var
  N: Integer;
  Scan: TScan;
  Op: TTransform;
begin
  if ParamStr(1) = 'samples' then Samples
  else
  begin
    CheckReport;
    for N in Lengths do
    begin
      for Scan := Low(Scan) to High(Scan) do CheckCalibration(Scan, N);
      for Op := Low(Op) to High(Op) do CheckTransform(Op, N);
    end;
    WriteLn('Calibration and transform checks passed');
  end;
end.
