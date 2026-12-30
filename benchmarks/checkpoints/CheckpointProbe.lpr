program CheckpointProbe;
{$mode objfpc}{$H+}{$J-}

uses
  Classes, SysUtils, Math, MathBase.SharedTypes, EngineeringLib.DSP,
  InterchangeLib.Models, BenchmarkAllocations;

type
  TShortStream = class(TMemoryStream)
    BytesRead: Integer;
    function Read(var Buffer; Count: LongInt): LongInt; override;
  end;

function TShortStream.Read(var Buffer; Count: LongInt): LongInt;
begin
  Result := inherited Read(Buffer, Min(Count, 3));
  Inc(BytesRead, Result);
end;

procedure Check(OK: Boolean; const Why: string);
begin
  if not OK then raise Exception.Create(Why);
end;

procedure Same(const A, B: TDoubleArray);
begin
  Check(Length(A) = Length(B), 'Length mismatch');
  if Length(A) > 0 then
    Check(CompareMem(@A[0], @B[0], 8 * Length(A)), 'Sample bits differ');
end;

function NewFilter: TStreamingSOSFilter;
begin
  Result := TStreamingSOSFilter.Create(
    TDSPKit.DesignButterworthSOS(irLowPass, 4, 48000, 10000));
end;

procedure Reload(var R: TPolyphaseResampler);
var
  Stream: TMemoryStream;
  Delay: Double;
begin
  Delay := R.DelaySamples;
  Stream := TMemoryStream.Create;
  try
    SavePolyphaseResampler(Stream, R);
    Stream.Position := 0;
    R := LoadPolyphaseResampler(Stream);
    Check(R.DelaySamples = Delay, 'Delay changed');
  finally
    Stream.Free;
  end;
end;

procedure TestSplits;
const
  Up: array[0..7] of Integer = (1, 6, 2, 3, 147, 160, 1, 512);
  Down: array[0..7] of Integer = (1, 9, 3, 2, 160, 147, 512, 1);
var
  I, K, N, L, Cases, Pos, Step, Seed: Integer;
  X, Y, A, B, Tail: TDoubleArray;
  Fresh, R, Saved: TPolyphaseResampler;
  S: TPolyphaseResamplerState;
  MinusZero: QWord;
begin
  Cases := 0;
  SetLength(X, 513);
  for I := 0 to High(X) do X[I] := (I mod 13 - 6) / 8;
  MinusZero := QWord(1) shl 63;
  Move(MinusZero, X[0], 8);
  for K := 0 to High(Up) do
  begin
    Fresh := TPolyphaseResampler.Create(Up[K], Down[K]);
    for N := 0 to 8 do
    begin
      Y := TDSPKit.ResamplePolyphase(Copy(X, 0, N), Up[K], Down[K]);
      for I := 0 to N do
      begin
        R := Fresh;
        A := R.ProcessBlock(Copy(X, 0, I));
        Saved := R;
        L := R.OutputCount(N-I);
        Reload(R);
        Same(nil, R.ProcessBlock(nil));
        Check(R.OutputCount(N-I) = L, 'Restored count');
        B := R.ProcessBlock(Copy(X, I, N-I));
        Check(Length(B) = L, 'Open count');
        Same(B, Saved.ProcessBlock(Copy(X, I, N-I)));
        L := R.OutputCount(0, True);
        Reload(R);
        Tail := R.Flush;
        Check(Length(Tail) = L, 'Tail count');
        Same(Tail, Saved.Flush);
        Same(Y, Concat(A, B, Tail));
        Inc(Cases);
      end;
    end;
    { Visit every offset in the reduced cycle, also when no output
      is produced. Test unity separately via the short signed-zero data. }
    R := Fresh;
    S := R.ExportState;
    for I := 1 to S.DownFactor do
    begin
      A := R.ProcessBlock(TDoubleArray.Create(0.0));
      Saved := R;
      Reload(R);
      Check(R.ExportState.Offset = (S.DownFactor - (I * S.UpFactor) mod S.DownFactor) mod S.DownFactor, 'Phase');
      Check(R.OutputCount(0, True) = Saved.OutputCount(0, True), 'Zero tail');
    end;
    Same(R.Flush, Saved.Flush);
    Reload(R);
    Same(nil, R.Flush);
    S := R.ExportState;
    Check((S.Lifecycle = rlClosed) and (S.Offset = 0), 'Closed metadata');
    for I := 0 to High(S.History) do
      Check(QWord(S.History[I]) = 0, 'Closed samples retained');
    try
      R.OutputCount(0);
      Check(False, 'Closed query');
    except on EDSPError do ; end;
    try
      R.ProcessBlock(nil);
      Check(False, 'Closed process');
    except on EDSPError do ; end;
    R.Reset;
    Same(R.ProcessBlock(X), Fresh.ProcessBlock(X));
    Same(R.Flush, Fresh.Flush);
  end;
  R := TPolyphaseResampler.Create(2, 3);
  Y := TDSPKit.ResamplePolyphase(X, 2, 3);
  Seed := 224;
  Pos := 0;
  A := nil;
  while Pos < Length(X) do
  begin
    Seed := (Seed * 25173 + 13849) mod 65536;
    Step := Min(1 + Seed mod 73, Length(X) - Pos);
    B := R.ProcessBlock(Copy(X, Pos, Step));
    A := Concat(A, B);
    Inc(Pos, Step);
    S := R.ExportState;
    Saved := TPolyphaseResampler.FromState(S);
    S.History[High(S.History)] := 100;
    try
      R.ProcessBlock(TDoubleArray.Create(NaN));
      Check(False, 'Accepted NaN');
    except on EDSPError do ; end;
    Reload(R);
    Same(R.ExportState.History, Saved.ExportState.History);
  end;
  Same(Y, Concat(A, R.Flush));
  WriteLn('splits=', Cases, ' phases and lifecycle passed');
end;

procedure Fixtures;
var
  Source: TShortStream;
  Dest: TMemoryStream;
  SOS: TStreamingSOSFilter;
  R: TPolyphaseResampler;
begin
  Source := TShortStream.Create;
  Dest := TMemoryStream.Create;
  try
    Source.LoadFromFile('fixtures.bin');
    SaveCubicSpline(Dest, LoadCubicSpline(Source));
    SaveStreamingFIR(Dest, LoadStreamingFIR(Source));
    SaveStandardization(Dest, LoadStandardization(Source));
    SaveScalarKalman(Dest, LoadScalarKalman(Source));
    SaveGLMPrediction(Dest, LoadGLMPrediction(Source));
    SavePLSPrediction(Dest, LoadPLSPrediction(Source));
    SOS := LoadStreamingSOS(Source, 14);
    SaveStreamingSOS(Dest, SOS);
    R := LoadPolyphaseResampler(Source, 48);
    SavePolyphaseResampler(Dest, R);
    SaveStreamingSOS(Dest, LoadStreamingSOS(Source, High(QWord)));
    SavePolyphaseResampler(Dest, LoadPolyphaseResampler(Source, High(QWord)));
    Check((Source.Position = Source.Size) and (Dest.Size = Source.Size)
      and CompareMem(Source.Memory, Dest.Memory, Dest.Size), 'Noncanonical fixture');
    Dest.SaveToFile('roundtrip.bin');
    Dest.Clear;
    try
      SaveStreamingSOS(Dest, Default(TStreamingSOSFilter));
      Check(False, 'Uninitialized SOS');
    except on EModelInterchangeError do ; end;
    try
      SavePolyphaseResampler(Dest, Default(TPolyphaseResampler));
      Check(False, 'Uninitialized resampler');
    except on EModelInterchangeError do ; end;
    Check(Dest.Size = 0, 'Partial invalid write');
  finally
    Dest.Free;
    Source.Free;
  end;
end;

procedure InvalidCases;
var
  Source: TShortStream;
  Cases: TFileStream;
  Kind, N, MaxRead, Count: LongWord;
  Cap: QWord;
begin
  Cases := TFileStream.Create('invalid.bin', fmOpenRead);
  try
    Count := 0;
    while Cases.Position < Cases.Size do
    begin
      Inc(Count);
      Cases.ReadBuffer(Kind, 4);
      Cases.ReadBuffer(Cap, 8);
      Cases.ReadBuffer(MaxRead, 4);
      Cases.ReadBuffer(N, 4);
      Source := TShortStream.Create;
      try
        if N > 0 then Source.CopyFrom(Cases, N);
        Source.Position := 0;
        try
          case Kind of
            7: LoadStreamingSOS(Source, Cap);
            8: LoadPolyphaseResampler(Source, Cap);
          else Check(False, 'Invalid test kind');
          end;
          Check(False, 'Accepted malformed case ' + IntToStr(Count));
        except on EModelInterchangeError do ; end;
        Check(Source.BytesRead <= MaxRead, 'Excess reads ' + IntToStr(Count));
      finally
        Source.Free;
      end;
    end;
    WriteLn('invalid=', Count);
  finally
    Cases.Free;
  end;
end;

{ Five timed batches on a warmed memory stream. The loaded records are
  local to each call so every iteration includes their finalization. }
procedure Timings(Stream: TMemoryStream; const F: TStreamingSOSFilter;
  const R: TPolyphaseResampler; Saving: Boolean);
var
  Start, Elapsed, Count: QWord;
  I, J: Integer;

  procedure Once;
  var
    Filter: TStreamingSOSFilter;
    Rate: TPolyphaseResampler;
  begin
    Stream.Position := 0;
    if Saving then
    begin
      SaveStreamingSOS(Stream, F);
      SavePolyphaseResampler(Stream, R);
    end
    else
    begin
      Filter := LoadStreamingSOS(Stream);
      Rate := LoadPolyphaseResampler(Stream);
    end;
  end;

begin
  Once;
  if Saving then Write('save_ns') else Write('load_ns');
  for I := 1 to 5 do
  begin
    Count := 0;
    Start := GetTickCount64;
    repeat
      for J := 1 to 16 do Once;
      Inc(Count, 16);
      Elapsed := GetTickCount64 - Start;
    until Elapsed >= 250;
    Write(' ', (Elapsed * 1000000) div Count);
  end;
  WriteLn;
end;

procedure Measure(Blocks, P, Q: Integer);
var
  F, G: TStreamingSOSFilter;
  R, T: TPolyphaseResampler;
  Stream: TMemoryStream;
  X, Y: TDoubleArray;
  I: Integer;
  Base, Live, Peak, SavePeak, LoadPeak: PtrUInt;
  SaveCalls, LoadCalls: QWord;
begin
  SetLength(X, 192);
  for I := 0 to High(X) do X[I] := (I mod 9 - 4) / 8;
  Stream := TMemoryStream.Create;
  try
    Base := GetFPCHeapStatus.CurrHeapUsed;
    F := NewFilter;
    R := TPolyphaseResampler.Create(P, Q);
    for I := 1 to Blocks do
    begin
      Y := R.ProcessBlock(F.ProcessBlock(X));
      Y := nil;
    end;
    Live := GetFPCHeapStatus.CurrHeapUsed;
    BeginAllocationCount(True);
    try
      SaveStreamingSOS(Stream, F);
      SavePolyphaseResampler(Stream, R);
    finally
      EndAllocationCount;
    end;
    SaveCalls := AllocationCalls;
    SavePeak := PeakExtraBytes;
    Stream.Position := 0;
    BeginAllocationCount(True);
    try
      G := LoadStreamingSOS(Stream);
      T := LoadPolyphaseResampler(Stream);
    finally
      EndAllocationCount;
    end;
    LoadCalls := AllocationCalls;
    LoadPeak := PeakExtraBytes;
    Peak := GetFPCHeapStatus.MaxHeapUsed;
    Same(F.State, G.State);
    WriteLn('bytes=', Stream.Size, ' live=', Live - Base, ' peak=', Peak - Base,
      ' save_calls=', SaveCalls, ' save_heap=', SavePeak,
      ' load_calls=', LoadCalls, ' load_heap=', LoadPeak);
    Timings(Stream, F, R, True);
    Timings(Stream, F, R, False);
    Same(R.Flush, T.Flush);
  finally
    Stream.Free;
  end;
end;

function Input(const Path: string): TDoubleArray;
var
  F: TFileStream;
begin
  Result := nil;
  F := TFileStream.Create(Path, fmOpenRead);
  try
    Check(F.Size mod 8 = 0, 'Input size');
    SetLength(Result, F.Size div 8);
    if F.Size > 0 then F.ReadBuffer(Result[0], F.Size);
  finally
    F.Free;
  end;
end;

procedure OutputVector(const Path: string; const Values: TDoubleArray);
var
  F: TFileStream;
begin
  F := TFileStream.Create(Path, fmCreate);
  try
    if Length(Values) > 0 then F.WriteBuffer(Values[0], Length(Values)*8);
  finally
    F.Free;
  end;
end;

procedure VerifyEncoding(const Path: string; const F: TStreamingSOSFilter;
  const R: TPolyphaseResampler);
var
  Original, Encoded: TMemoryStream;
begin
  Original := TMemoryStream.Create;
  Encoded := TMemoryStream.Create;
  try
    Original.LoadFromFile(Path);
    SaveStreamingSOS(Encoded, F);
    SavePolyphaseResampler(Encoded, R);
    Check((Original.Size = Encoded.Size) and
      CompareMem(Original.Memory, Encoded.Memory, Original.Size), 'Re-encoded state differs');
  finally
    Encoded.Free;
    Original.Free;
  end;
end;

procedure Process(const Mode, Source, Dest, Checkpoint: string; P, Q: Integer);
var
  F: TStreamingSOSFilter;
  R: TPolyphaseResampler;
  Stream: TFileStream;
  X, Filtered, Y, Tail: TDoubleArray;
  N, L: SizeInt;
  Delay: Double;
begin
  X := Input(Source);
  if (Mode = 'resume') or (Mode = 'fresh-sos') or (Mode = 'fresh-rate') then
  begin
    Stream := TFileStream.Create(Checkpoint, fmOpenRead);
    try
      F := LoadStreamingSOS(Stream);
      R := LoadPolyphaseResampler(Stream);
      Check(Stream.Position = Stream.Size, 'Extra checkpoint bytes');
    finally
      Stream.Free;
    end;
    VerifyEncoding(Checkpoint, F, R);
    if Mode = 'fresh-sos' then F.Reset;
    if Mode = 'fresh-rate' then R.Reset;
  end
  else
  begin
    Check((Mode = 'write') or (Mode = 'control'), 'Unknown command');
    F := NewFilter;
    R := TPolyphaseResampler.Create(P, Q);
  end;
  N := R.OutputCount(Length(X));
  L := R.OutputCount(Length(X), True);
  Delay := R.DelaySamples;
  Filtered := F.ProcessBlock(X);
  Y := R.ProcessBlock(Filtered);
  Check(N = Length(Y), 'Wrong prediction');
  if Mode = 'write' then
  begin
    Stream := TFileStream.Create(Checkpoint, fmCreate);
    try
      SaveStreamingSOS(Stream, F);
      SavePolyphaseResampler(Stream, R);
    finally
      Stream.Free;
    end;
  end
  else
  begin
    Tail := R.Flush;
    Check(N + Length(Tail) = L, 'Wrong predicted tail');
    Same(nil, R.Flush);
    OutputVector(Dest + '.tail', Tail);
  end;
  OutputVector(Dest + '.filtered', Filtered);
  OutputVector(Dest + '.open', Y);
  OutputVector(Dest + '.delay', TDoubleArray.Create(Delay));
end;

begin
  if ParamStr(1) = 'check' then
  begin
    Fixtures;
    InvalidCases;
    TestSplits;
  end
  else if ParamStr(1) = 'measure' then
    Measure(StrToInt(ParamStr(2)), StrToInt(ParamStr(3)), StrToInt(ParamStr(4)))
  else
    Process(ParamStr(1), ParamStr(2), ParamStr(3), ParamStr(4),
      StrToInt(ParamStr(5)), StrToInt(ParamStr(6)));
end.
