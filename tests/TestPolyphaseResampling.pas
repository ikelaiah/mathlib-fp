unit TestPolyphaseResampling;

{$mode objfpc}{$H+}{$J-}

interface

uses
  SysUtils, Math, fpcunit, testregistry, MathBase.SharedTypes,
  EngineeringLib.Signal, EngineeringLib.DSP;

type
  TTestPolyphaseResampling = class(TTestCase)
  published
    procedure TestDirectConvolution;
    procedure TestPartitions;
    procedure TestLongBlocksAndRingWrap;
    procedure TestCountsAndDelay;
    procedure TestCopyAndReset;
    procedure TestClosedAndEmpty;
    procedure TestIdentityAndReduction;
    procedure TestInvalidArguments;
    procedure TestArithmeticLimits;
    procedure TestBlockRollback;
    procedure TestFlushRollback;
    procedure TestLegacyInterpolation;
  end;

implementation

procedure Exact(const Expected, Actual: TDoubleArray);
begin
  TAssert.AssertEquals('sample count', Length(Expected), Length(Actual));
  if Length(Expected) > 0 then
    TAssert.AssertTrue('identical samples including signed zero',
      CompareMem(@Expected[0], @Actual[0], Length(Expected) * SizeOf(Double)));
end;

function Samples(N: Integer): TDoubleArray;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, N);
  for I := 0 to N - 1 do Result[I] := ((17 * I + 3) mod 31 - 15) / 16;
end;

procedure TTestPolyphaseResampling.TestDirectConvolution;
const
  Up: array[0..4] of Integer = (2, 3, 1, 4, 5);
  Down: array[0..4] of Integer = (3, 2, 4, 1, 3);
var
  X, Zeros, H, Full, Y: TDoubleArray;
  I, K, R: Integer;
begin
  { Explicit insertion, convolution and decimation for small coprime
    ratios. The separate decimal oracle also verifies the tap design. }
  X := Samples(71);
  for K := 0 to High(Up) do
  begin
    R := Max(Up[K], Down[K]);
    H := TSignalKit.DesignFIRLowPass(7 / Double(16 * R), 32 * R, wtHamming);
    Zeros := nil;
    SetLength(Zeros, High(X) * Up[K] + 1);
    for I := 0 to High(X) do Zeros[I * Up[K]] := X[I];
    Full := TSignalKit.ApplyFIRFilter(Zeros, H);
    Y := TDSPKit.ResamplePolyphase(X, Up[K], Down[K]);
    AssertEquals(High(Full) div Down[K] + 1, Length(Y));
    for I := 0 to High(Y) do
      AssertEquals('full causal output', Full[I * Down[K]] * Up[K], Y[I], 1e-11);
  end;
end;

procedure TTestPolyphaseResampling.TestPartitions;
const
  P: array[0..4] of Integer = (2, 3, 1, 4, 5);
  Q: array[0..4] of Integer = (3, 2, 4, 1, 3);
var
  S, Fresh: TPolyphaseResampler;
  X, Expected, Y, Block: TDoubleArray;
  N, I, K, Mask, Start, Count: Integer;
begin
  for K := 0 to High(P) do
  begin
    Fresh := TPolyphaseResampler.Create(P[K], Q[K]);
    for N := 1 to 8 do
    begin
      X := Samples(N);
      Expected := TDSPKit.ResamplePolyphase(X, P[K], Q[K]);
      for Mask := 0 to (1 shl (N - 1)) - 1 do
      begin
        S := Fresh;
        Start := 0;
        Y := nil;
        for I := 1 to N do
          if (I = N) or ((Mask and (1 shl (I - 1))) <> 0) then
          begin
            AssertEquals(Length(Expected) - Length(Y), S.OutputCount(N - Start, True));
            Count := S.OutputCount(I - Start);
            Block := S.ProcessBlock(Copy(X, Start, I - Start));
            AssertEquals(Count, Length(Block));
            Y := Concat(Y, Block);
            Exact(nil, S.ProcessBlock(nil));
            Start := I;
          end;
        AssertEquals(Length(Expected) - Length(Y), S.OutputCount(0, True));
        Exact(Expected, Concat(Y, S.Flush));
        Exact(nil, S.Flush);
      end;
    end;
  end;
end;

procedure TTestPolyphaseResampling.TestLongBlocksAndRingWrap;
const
  P: array[0..5] of Integer = (147, 160, 1, 512, 511, 512);
  Q: array[0..5] of Integer = (160, 147, 512, 1, 512, 511);
var
  K, N, Pos, Step: Integer;
  S: TPolyphaseResampler;
  X, Y: TDoubleArray;
begin
  for K := 0 to High(P) do
  begin
    S := TPolyphaseResampler.Create(P[K], Q[K]);
    N := 1201;
    if P[K] = 1 then N := 33001;
    if Q[K] = 1 then N := 67;
    X := Samples(N);
    Y := nil;
    Pos := 0;
    while Pos < N do
    begin
      Step := Min(N - Pos, 1 + (Pos * 13) mod 193);
      Y := Concat(Y, S.ProcessBlock(Copy(X, Pos, Step)));
      Inc(Pos, Step);
    end;
    Exact(TDSPKit.ResamplePolyphase(X, P[K], Q[K]), Concat(Y, S.Flush));
  end;
end;

procedure TTestPolyphaseResampling.TestCountsAndDelay;
var
  S: TPolyphaseResampler;
  Y: TDoubleArray;
begin
  S := TPolyphaseResampler.Create(2, 3);
  AssertEquals(16.0, S.DelaySamples, 0);
  AssertEquals(3201, S.OutputCount(4801));
  AssertEquals(3233, S.OutputCount(4801, True));
  AssertEquals(1602, Length(S.ProcessBlock(Samples(2402))));
  AssertEquals(1599, S.OutputCount(2399));
  AssertEquals(1599, Length(S.ProcessBlock(Samples(2399))));
  AssertEquals(32, Length(S.Flush));
  AssertEquals(16.0, S.DelaySamples, 0);
  S := TPolyphaseResampler.Create(5, 3);
  AssertEquals(80 / 3, S.DelaySamples, 1e-12);
  Y := TDSPKit.ResamplePolyphase(TDoubleArray.Create(0, 0, 1), 5, 3);
  AssertTrue('fractional delay plus input offset', Y[30] = MaxValue(Y));
end;

procedure TTestPolyphaseResampling.TestCopyAndReset;
var
  S, Other: TPolyphaseResampler;
  X, Block, Head, Reference: TDoubleArray;
begin
  X := Samples(57);
  S := TPolyphaseResampler.Create(2, 3);
  Head := S.ProcessBlock(X);
  Other := S;
  Block := Samples(5);
  Reference := TDSPKit.ResamplePolyphase(Concat(X, Block), 2, 3);
  X[High(X)] := 999;
  S.ProcessBlock(Samples(31));
  S.Reset;
  Block := Other.ProcessBlock(Block);
  Exact(Reference, Concat(Head, Block, Other.Flush));
  Head := S.ProcessBlock(X);
  Exact(TDSPKit.ResamplePolyphase(X, 2, 3), Concat(Head, S.Flush));
end;

procedure TTestPolyphaseResampling.TestClosedAndEmpty;
var
  S: TPolyphaseResampler;
begin
  S := TPolyphaseResampler.Create(3, 2);
  Exact(nil, TDSPKit.ResamplePolyphase(nil, 3, 2));
  AssertEquals(0, S.OutputCount(0, True));
  Exact(nil, S.ProcessBlock(nil));
  Exact(nil, S.Flush);
  Exact(nil, S.Flush);
  try
    S.ProcessBlock(nil);
    Fail('block after flush');
  except on EDSPError do ; end;
  try
    S.OutputCount(1);
    Fail('count after flush');
  except on EDSPError do ; end;
  S.Reset;
  AssertEquals(2, Length(S.ProcessBlock(Samples(1))));
  AssertEquals(47, Length(S.Flush));
end;

procedure TTestPolyphaseResampling.TestIdentityAndReduction;
var
  S: TPolyphaseResampler;
  X, Y: TDoubleArray;
begin
  S := TPolyphaseResampler.Create(High(SizeInt), High(SizeInt));
  X := TDoubleArray.Create(1.0, -0.0, -3.0);
  Y := S.ProcessBlock(X);
  Exact(X, Y);
  Y[0] := 2;
  AssertEquals(1.0, X[0], 0);
  Exact(nil, S.Flush);
  AssertEquals(0.0, S.DelaySamples, 0);
  Exact(X, TDSPKit.ResamplePolyphase(X, 7, 7));
  Exact(TDSPKit.ResamplePolyphase(X, 2, 3), TDSPKit.ResamplePolyphase(X, 1024, 1536));
  try
    TDSPKit.ResamplePolyphase(TDoubleArray.Create(Infinity), 1, 1);
    Fail('identity must reject infinity');
  except on EDSPError do ; end;
end;

procedure TTestPolyphaseResampling.TestInvalidArguments;
var
  S: TPolyphaseResampler;

  procedure BadRatio(A, B: SizeInt);
  begin
    try
      TDSPKit.ResamplePolyphase(nil, A, B);
      Fail('invalid ratio even on empty input');
    except on EDSPError do ; end;
  end;

begin
  BadRatio(0, 2);
  BadRatio(2, 0);
  BadRatio(-1, 1);
  BadRatio(1, -1);
  BadRatio(513, 1);
  BadRatio(1, 513);
  S := Default(TPolyphaseResampler);
  try S.ProcessBlock(nil); Fail('uninitialized block'); except on EDSPError do ; end;
  try S.OutputCount(0); Fail('uninitialized count'); except on EDSPError do ; end;
  try S.DelaySamples; Fail('uninitialized delay'); except on EDSPError do ; end;
  try S.Reset; Fail('uninitialized reset'); except on EDSPError do ; end;
  try S.Flush; Fail('uninitialized flush'); except on EDSPError do ; end;
end;

procedure TTestPolyphaseResampling.TestArithmeticLimits;
const
  Limit = High(SizeInt) div SizeOf(Double);
var
  S: TPolyphaseResampler;
  MaxFinal: SizeInt;

  procedure BadCount(N: SizeInt; Finish: Boolean);
  begin
    try
      S.OutputCount(N, Finish);
      Fail('invalid input or output size');
    except on EDSPError do ; end;
  end;

begin
  S := TPolyphaseResampler.Create(511, 512);
  BadCount(-1, False);
  BadCount(Limit + 1, False);
  AssertTrue(S.OutputCount(Limit) = Limit - Limit div 512);
  S := TPolyphaseResampler.Create(512, 1);
  AssertTrue(S.OutputCount(Limit div 512) = (Limit div 512) * 512);
  BadCount(Limit div 512 + 1, False);
  MaxFinal := (Limit - (16385 - 512)) div 512;
  AssertTrue(S.OutputCount(MaxFinal, True) = MaxFinal * 512 + 16385 - 512);
  BadCount(MaxFinal + 1, True);
  AssertEquals(0, S.OutputCount(0, True));
end;

procedure TTestPolyphaseResampling.TestBlockRollback;
var
  S, Original: TPolyphaseResampler;
  Bad, X, H: TDoubleArray;
  I: Integer;
begin
  S := TPolyphaseResampler.Create(2, 3);
  S.ProcessBlock(Samples(2));
  Original := S;
  try
    S.ProcessBlock(TDoubleArray.Create(3, NaN));
    Fail('hidden nonfinite input');
  except on EDSPError do ; end;
  { Input 2 + 49 is on the decimated grid. Align signs so that the
    absolute coefficient sum overflows after several valid outputs. }
  H := TSignalKit.DesignFIRLowPass(7 / Double(48), 96);
  SetLength(Bad, 50);
  for I := 1 to 49 do
    if H[98 - 2*I] < 0 then Bad[I] := -MaxDouble else Bad[I] := MaxDouble;
  try
    S.ProcessBlock(Bad);
    Fail('overflow');
  except on EDSPError do ; end;
  X := Samples(53);
  Exact(Original.ProcessBlock(X), S.ProcessBlock(X));
  Exact(Original.Flush, S.Flush);
end;

procedure TTestPolyphaseResampling.TestFlushRollback;
var
  S: TPolyphaseResampler;
  Bad: TDoubleArray;
  I, N: Integer;
begin
  S := TPolyphaseResampler.Create(2, 3);
  Bad := TDoubleArray.Create(MaxDouble, MaxDouble, MaxDouble);
  S.ProcessBlock(Bad);
  N := S.OutputCount(0, True);
  for I := 1 to 2 do
  begin
    try
      S.Flush;
      Fail('overflow in tail');
    except on EDSPError do ; end;
    AssertEquals(N, S.OutputCount(0, True));
  end;
  S.Reset;
  Exact(nil, S.Flush);
end;

procedure TTestPolyphaseResampling.TestLegacyInterpolation;
var
  X: TDoubleArray;
begin
  X := TDoubleArray.Create(0, 10, 20, 30);
  Exact(TDoubleArray.Create(0, 15, 30), TDSPKit.ResampleRational(X, 2, 3));
  Exact(TDoubleArray.Create(0, 15, 30), TDSPKit.ResampleLinear(X, 3));
  Exact(TDoubleArray.Create(0), TDSPKit.ResampleRational(X, 1, 4));
  Exact(TDoubleArray.Create(0, 10, 20, 30), TDSPKit.ResampleRational(X, 700, 700));
  Exact(nil, TDSPKit.ResampleRational(nil, 1, 2));
end;

initialization
  RegisterTest(TTestPolyphaseResampling);

end.
