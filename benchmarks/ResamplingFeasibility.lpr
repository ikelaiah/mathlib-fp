program ResamplingFeasibility;
{$mode objfpc}{$H+}{$J-}

uses
  {$ifdef windows}Windows,{$else}BaseUnix, Linux,{$endif}
  SysUtils, Math, MathBase.SharedTypes, EngineeringLib.Signal,
  EngineeringLib.DSP, ResamplingPrototype, BenchmarkAllocations;

procedure Check(OK: Boolean; const Reason: string);
begin
  if not OK then raise Exception.Create('FAIL: ' + Reason);
end;

procedure Same(const A, B: TDoubleArray; const Reason: string);
var
  I: SizeInt;
begin
  Check(Length(A) = Length(B), Reason + ' length');
  for I := 0 to High(A) do Check(A[I] = B[I], Reason);
end;

procedure FirPrerequisite;
var
  X, H, Zeros, Y, Block: TDoubleArray;
  F: TStreamingFIR;
  I, K: Integer;
  Re, Im, W, Gain, FirError: Double;
begin
  H := TSignalKit.DesignFIRLowPass(14000 / 96000, 96, wtHamming);
  SetLength(X, 259);
  for I := 0 to High(X) do X[I] := Cos(0.123 * I);
  F := TStreamingFIR.Create(H);
  SetLength(Zeros, High(H));
  Y := nil;
  I := 0;
  while I < Length(X) do
  begin
    Block := F.ProcessBlock(Copy(X, I, 1 + (I * 13) mod 41));
    Inc(I, Length(Block));
    Y := Concat(Y, Block);
  end;
  Y := Concat(Y, F.ProcessBlock(Zeros));
  F.Reset;
  Same(Y, F.ProcessBlock(Concat(X, Zeros)), 'FIR chunk invariance');
  { The two existing FIR kernels round intermediates differently on i386.
    Use TestAppliedNumerics' comparison tolerance only across kernels. }
  Block := TSignalKit.ApplyFIRFilter(X, H);
  Check(Length(Y) = Length(Block), 'FIR convolution length');
  FirError := 0;
  for I := 0 to High(Y) do
    FirError := Max(FirError, Abs(Y[I] - Block[I]));
  Write('FIR error=', FirError, ' kHz/gain');
  Check(FirError <= 1e-15, 'FIR full convolution');
  for K := 10 to 20 do
  begin
    Re := 0;
    Im := 0;
    for I := 0 to High(H) do
    begin
      W := 2 * Pi * K * (I - 48) / 96;
      Re := Re + H[I] * Cos(W);
      Im := Im + H[I] * Sin(W);
    end;
    Gain := Hypot(Re, Im);
    Check(Abs(Im) < 1e-12, 'FIR linear phase');
    if K = 14 then Check(Abs(Gain - 0.5) < 0.002, 'FIR cutoff');
    Write(' ', K, '/', Gain:0:6);
  end;
  WriteLn;
end;

function ReadVector(var F: Text; N: Integer): TDoubleArray;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, N);
  for I := 0 to N - 1 do ReadLn(F, Result[I]);
end;

procedure FilterSweep;
var
  R, I: Integer;
  Stream: TProbe;
  H: TDoubleArray;
  DC, MaxDC, MaxSym: Double;
begin
  MaxDC := 0;
  MaxSym := 0;
  for R := 2 to 512 do
  begin
    Stream := TProbe.Create(1, R);
    H := Stream.UnitTaps;
    Check(Length(H) = 32 * R + 1, 'sweep order');
    DC := 0;
    for I := 0 to High(H) do
    begin
      DC := DC + H[I];
      MaxSym := Max(MaxSym, Abs(H[I] - H[High(H)-I]));
    end;
    MaxDC := Max(MaxDC, Abs(1 - DC));
  end;
  Check((MaxDC <= 1e-12) and (MaxSym <= 1e-12), 'filter sweep');
  WriteLn('R=2..512 max DC error=', MaxDC, ' symmetry=', MaxSym);
end;

procedure Oracle(const FileName: string);
var
  F: Text;
  Cases, C, Up, Down, N, T, OpenN, FinalN, I, Total: Integer;
  X, ExpectedH, H, Y, Expected, Before: TDoubleArray;
  S: TProbe;
  DC, TapError, OutputError, Symmetry, UnitError, Diff: Double;
begin
  AssignFile(F, FileName);
  Reset(F);
  ReadLn(F, Cases);
  Total := 0;
  TapError := 0;
  OutputError := 0;
  UnitError := 0;
  Symmetry := 0;
  for C := 1 to Cases do
  begin
    ReadLn(F, Up, Down, N, T, OpenN, FinalN);
    X := ReadVector(F, N);
    ExpectedH := ReadVector(F, T);
    Expected := ReadVector(F, FinalN);
    S := TProbe.Create(Up, Down);
    H := S.UnitTaps;
    Check(Length(H) = T, 'tap count');
    DC := 0;
    for I := 0 to T - 1 do
    begin
      DC := DC + H[I];
      TapError := Max(TapError, Abs(H[I] - ExpectedH[I]));
      Symmetry := Max(Symmetry, Abs(H[I] - H[T-1-I]));
    end;
    UnitError := Max(UnitError, Abs(1 - DC));
    Check(TapError <= 1e-12, 'reference taps');
    Check((Symmetry <= 1e-12) and (UnitError <= 1e-12), 'FIR properties');
    Check(S.Preview(N) = OpenN, 'open count');
    Check(S.Preview(N, True) = FinalN, 'final count');
    Before := Copy(X);
    Y := Batch(X, Up, Down);
    Same(X, Before, 'borrowed input');
    Check(Length(Y) = FinalN, 'oracle length');
    for I := 0 to High(Y) do
    begin
      Diff := Abs(Y[I] - Expected[I]);
      OutputError := Max(OutputError, Diff);
      Check(Diff <= 1e-11 * Max(1.0, Abs(Expected[I])), 'reference sample');
    end;
    Inc(Total, FinalN);
  end;
  CloseFile(F);
  WriteLn('oracle cases=', Cases, ' outputs=', Total, ' max=', OutputError:0:17,
    ' tap=', TapError:0:17, ' symmetry=', Symmetry:0:17, ' DC=', UnitError:0:17);
end;

procedure StreamCases;
const
  P: array[0..10] of Integer = (1,2,6,3,1,4,147,160,5,511,512);
  Q: array[0..10] of Integer = (1,3,9,2,4,1,160,147,3,512,511);
var
  I, J, A, Start, Mask, N, Cases, Seed, B: Integer;
  X, Y, Segment, Expected, Tail: TDoubleArray;
  S, Initial: TProbe;

  procedure Feed(Count: Integer);
  var
    Predicted: SizeInt;
  begin
    Predicted := S.Preview(Count);
    Segment := S.Process(Copy(X, Start, Count));
    Check(Length(Segment) = Predicted, 'block prediction');
    Y := Concat(Y, Segment);
    Inc(Start, Count);
  end;

  procedure Finish;
  var
    Predicted: SizeInt;
  begin
    Predicted := S.Preview(0, True);
    Tail := S.Flush;
    Check(Length(Tail) = Predicted, 'tail prediction');
    Same(Concat(Y, Tail), Expected, 'partition');
    Check(Length(S.Flush) = 0, 'duplicate flush');
    Inc(Cases);
  end;

begin
  Cases := 0;
  Seed := 23;
  for A := 0 to High(P) do
  begin
    Initial := TProbe.Create(P[A], Q[A]);
    for N := 1 to 8 do
    begin
      SetLength(X, N);
      for I := 0 to N - 1 do X[I] := (2 * I - 5) / 16;
      Expected := Batch(X, P[A], Q[A]);
      for Mask := 0 to (1 shl (N - 1)) - 1 do
      begin
        S := Initial;
        Start := 0;
        Y := nil;
        for J := 1 to N do
          if (J = N) or ((Mask and (1 shl (J-1))) <> 0) then
          begin
            Feed(J - Start);
            Feed(0);
          end;
        Finish;
      end;
    end;
    SetLength(X, 4801);
    for I := 0 to High(X) do X[I] := Sin(I * 0.37);
    Expected := Batch(X, P[A], Q[A]);
    S.Reset;
    Y := nil;
    Start := 0;
    while Start < Length(X) do
    begin
      Seed := (Seed * 25173 + 13849) mod 65536;
      B := Min(1 + Seed mod 117, Length(X) - Start);
      Check(S.Preview(Length(X) - Start, True) = Length(Expected) - Length(Y),
        'remaining count');
      Feed(B);
    end;
    Finish;
  end;
  Same(Batch(X, 6, 9), Batch(X, 2, 3), 'reduced ratio');
  WriteLn('exact partitions=', Cases);
end;

function Amplitude(const Y: TDoubleArray; Bin: Integer): Double;
var
  I: Integer;
  Re, Im, W: Double;
begin
  Re := 0;
  Im := 0;
  for I := 64 to 3135 do
  begin
    W := 2 * Pi * Bin * I / 32;
    Re := Re + Y[I] * Cos(W);
    Im := Im + Y[I] * Sin(W);
  end;
  Result := 2 * Hypot(Re, Im) / 3072;
end;

procedure Tones;
var
  I, K: Integer;
  X, Y, Z: TDoubleArray;
  Level, Ripple: Double;
  S: TProbe;
begin
  S := TProbe.Create(5, 3);
  Check(Abs(S.Delay - 80 / 3) < 1e-12, 'fractional delay');
  S := TProbe.Create(2, 3);
  Check(S.Delay = 16, 'integer delay');
  SetLength(X, 4801);
  X[0] := 1;
  Y := Batch(X, 2, 3);
  for I := 0 to High(Y) do
    if I <> 16 then Check(Abs(Y[I]) < Y[16], 'impulse peak');
  for K in [1, 12, 20] do
  begin
    for I := 0 to High(X) do X[I] := Sin(2 * Pi * K * I / 48);
    Y := Batch(X, 2, 3);
    Level := Amplitude(Y, Min(K, 32 - K));
    if K = 20 then Check(Level <= 0.002, 'alias')
    else Check(Abs(1 - Level) <= 0.005, 'passband');
    WriteLn(K, ' kHz amplitude=', Level:0:10);
    Z := S.Process(Copy(X, 0, 2402));
    Z := Concat(Z, S.Process(Copy(X, 2402, 2399)));
    Check(Length(Z) = 3201, 'split count');
    Same(Concat(Z, S.Flush), Y, 'split tone');
    S.Reset;
  end;
  for I := 0 to High(X) do X[I] := 1;
  Y := Batch(X, 2, 3);
  Ripple := 0;
  for I := 64 to 3135 do Ripple := Max(Ripple, Abs(1 - Y[I]));
  Check(Ripple <= 0.001, 'constant ripple');
  WriteLn('steady DC ripple=', Ripple:0:10);
end;

procedure Limits;
var
  S: TProbe;
  Limit: SizeInt;

  procedure InvalidRatio(A, B: SizeInt);
  begin
    try
      TProbe.Create(A, B);
      Check(False, 'accepted bad ratio');
    except on EDSPError do Exit; end;
  end;

  procedure InvalidCount(N: SizeInt; Finish: Boolean);
  begin
    try
      S.Preview(N, Finish);
      Check(False, 'accepted bad count');
    except on EDSPError do Exit; end;
  end;

begin
  InvalidRatio(0, 1);
  InvalidRatio(-1, 1);
  InvalidRatio(1, 0);
  InvalidRatio(1, -1);
  InvalidRatio(513, 1);
  InvalidRatio(1, 513);
  S := TProbe.Create(High(SizeInt), High(SizeInt));
  Check(S.Preview(MaxSamples, True) = MaxSamples, 'unity limit');
  InvalidCount(-1, False);
  InvalidCount(MaxSamples + 1, False);
  S := TProbe.Create(512, 1);
  Limit := MaxSamples div 512;
  Check(S.Preview(Limit) = Limit * 512, 'expansion limit');
  InvalidCount(Limit + 1, False);
  InvalidCount(Limit, True);
  Limit := (MaxSamples - (16385 - 512)) div 512;
  Check(S.Preview(Limit, True) = Limit * 512 + 16385 - 512, 'tail limit');
  InvalidCount(Limit + 1, True);
  S := TProbe.Create(1, 512);
  Check(S.Preview(MaxSamples) = MaxSamples div 512 + 1, 'down limit');
  S := TProbe.Create(511, 512);
  Check(S.Preview(MaxSamples) = MaxSamples - MaxSamples div 512, 'product limit');
  Check(S.Payload = (16385 + 32) * 8, 'near-unity storage');
  S := TProbe.Create(1, 512);
  Check(S.Payload = (16385 + 16384) * 8, 'maximum storage');
  WriteLn('SizeInt bits=', SizeOf(SizeInt)*8, ' byte-safe samples=', MaxSamples);
end;

procedure StateTests;
var
  S, Saved: TProbe;
  X, Y, Bad, H, Part: TDoubleArray;
  I: Integer;

  procedure Reject(const Input: TDoubleArray);
  begin
    try
      S.Process(Input);
      Check(False, 'block should fail');
    except on EDSPError do Exit; end;
  end;

begin
  S := Default(TProbe);
  Reject(nil);
  S := TProbe.Create(2, 3);
  Check(Length(S.Flush) = 0, 'empty flush');
  Check(Length(S.Flush) = 0, 'empty twice');
  Reject(nil);
  S.Reset;
  X := TDoubleArray.Create(0.5, -0.25, 0.75, 1.0);
  Part := S.Process(X);
  Saved := S;
  Reject(TDoubleArray.Create(1, NaN));
  Reject(TDoubleArray.Create(Infinity));
  H := S.UnitTaps;
  SetLength(Bad, 50);
  for I := 0 to 48 do
    if H[96 - 2 * I] < 0 then Bad[I] := -MaxDouble else Bad[I] := MaxDouble;
  { Align the signed inputs to an output with tap zero at input 48. }
  S.Reset;
  Reject(Bad);
  Check(S.Preview(0, True) = 0, 'premature commit');
  Same(S.Process(X), Part, 'overflow retry');
  X[0] := 99;
  Part[0] := 99;
  Y := S.Process(X);
  S.Reset;
  Same(Y, Saved.Process(X), 'copy isolation');
  X[0] := 0.5;
  Part := S.Process(X);
  Reject(TDoubleArray.Create(0.25, NaN));
  Y := S.Process(X);
  Y := Concat(Part, Y, S.Flush);
  Same(Y, Batch(Concat(X, X), 2, 3), 'failure rollback');
  S := TProbe.Create(1, 1);
  Y := S.Process(X);
  Y[0] := -3;
  Check(X[0] = 0.5, 'unity alias');
  Same(S.Process(X), X, 'unity');
  X[1] := -0.0;
  Check(QWord(X[1]) = QWord(1) shl 63, 'negative zero fixture');
  Y := Batch(X, 7, 7);
  Check(CompareMem(@Y[0], @X[0], Length(X) * SizeOf(Double)), 'unity bits');
  Reject(TDoubleArray.Create(Infinity));
end;

{$I ResamplingMeasurements.inc}

begin
  if ParamCount = 2 then
    Measure(ParamStr(1), StrToInt(ParamStr(2)))
  else
  begin
    FirPrerequisite;
    FilterSweep;
    Oracle(ParamStr(1));
    StreamCases;
    Tones;
    Limits;
    StateTests;
    WriteLn('Resampling feasibility: PASS');
  end;
end.
