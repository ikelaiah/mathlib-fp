unit TestDSPCheckpoints;

{$mode objfpc}{$H+}{$J-}

interface

uses
  Classes, SysUtils, Math, fpcunit, testregistry, MathBase.SharedTypes,
  EngineeringLib.DSP, InterchangeLib.Models;

type
  TDSPCheckpointTest = class(TTestCase)
  published
    procedure TestDetachedHistory;
    procedure TestInvalidCoreState;
    procedure TestZeroSignalAndClosure;
    procedure TestUnityAndReset;
    procedure TestCascadeContinuation;
    procedure TestCanonicalFixtures;
    procedure TestInvalidFixtures;
    procedure TestReadBudgets;
    procedure TestInvalidSavesAndStreamErrors;
  end;

implementation

{$I DSPCheckpointFixtures.inc}

type
  { Read through a pipe-like stream. Seeking or querying Size must fail. }
  TShortReader = class(TStream)
    Source: TMemoryStream;
    function Read(var Buffer; Count: LongInt): LongInt; override;
    function Write(const Buffer; Count: LongInt): LongInt; override;
    function Seek(const Offset: Int64; Origin: TSeekOrigin): Int64; override;
  end;

function TShortReader.Read(var Buffer; Count: LongInt): LongInt;
begin
  if Source = nil then raise EReadError.Create('read failed');
  Result := Source.Read(Buffer, Min(Count, 3));
end;

function TShortReader.Write(const Buffer; Count: LongInt): LongInt;
begin
  Result := 0;
  raise EWriteError.Create('write failed');
end;

function TShortReader.Seek(const Offset: Int64; Origin: TSeekOrigin): Int64;
begin
  Result := 0;
  raise EStreamError.Create('unexpected seek');
end;

procedure SameBits(const Expected, Actual: TDoubleArray);
begin
  TAssert.AssertEquals('length', Length(Expected), Length(Actual));
  if Length(Expected) > 0 then
    TAssert.AssertTrue('sample bits', CompareMem(@Expected[0], @Actual[0],
      Length(Expected) * SizeOf(Double)));
end;

procedure RejectState(const S: TPolyphaseResamplerState);
begin
  try
    TPolyphaseResampler.FromState(S);
    TAssert.Fail('accepted invalid resampler state');
  except on EDSPError do ; end;
end;

procedure RejectObject(Stream: TStream; SOS: Boolean; Cap: QWord;
  const Reason: string = 'invalid checkpoint');
begin
  try
    if SOS then LoadStreamingSOS(Stream, Cap)
    else LoadPolyphaseResampler(Stream, Cap);
    TAssert.Fail('accepted ' + Reason);
  except on EModelInterchangeError do ; end;
end;

function RoundTrip(const R: TPolyphaseResampler): TPolyphaseResampler;
var
  Stream: TMemoryStream;
begin
  Stream := TMemoryStream.Create;
  try
    SavePolyphaseResampler(Stream, R);
    Stream.Position := 0;
    Result := LoadPolyphaseResampler(Stream);
  finally
    Stream.Free;
  end;
end;

procedure TDSPCheckpointTest.TestDetachedHistory;
var
  R, Restored: TPolyphaseResampler;
  S: TPolyphaseResamplerState;
  X: TDoubleArray;
  I: Integer;
begin
  R := TPolyphaseResampler.Create(6, 9);
  SetLength(X, 53);
  for I := 0 to High(X) do X[I] := I;
  R.ProcessBlock(Copy(X, 0, 47));
  R.ProcessBlock(Copy(X, 47, 6));
  S := R.ExportState;
  AssertEquals(1, S.FilterRevision);
  AssertTrue((S.UpFactor = 2) and (S.DownFactor = 3));
  AssertTrue('started flag', S.Lifecycle = rlStarted);
  AssertEquals('phase offset', 2, S.Offset);
  AssertTrue('oldest retained sample', S.History[0] = 5);
  SameBits(Copy(X, 5, 48), S.History);
  Restored := TPolyphaseResampler.FromState(S);
  S.History[47] := -100;
  SameBits(Copy(X, 5, 48), R.ExportState.History);
  SameBits(Copy(X, 5, 48), Restored.ExportState.History);
  SameBits(R.ProcessBlock(X), Restored.ProcessBlock(X));
  SameBits(R.Flush, Restored.Flush);
end;

procedure TDSPCheckpointTest.TestInvalidCoreState;
var
  R: TPolyphaseResampler;
  S: TPolyphaseResamplerState;
  Bits: QWord;
begin
  R := Default(TPolyphaseResampler);
  try
    R.ExportState;
    Fail('uninitialized export');
  except on EDSPError do ; end;
  R := TPolyphaseResampler.Create(2, 3);
  S := R.ExportState;
  S.FilterRevision := 2;
  RejectState(S);
  S := R.ExportState;
  S.Offset := 1;
  RejectState(S);
  S.Offset := 0;
  Bits := QWord(1) shl 63;
  Move(Bits, S.History[0], SizeOf(Bits));
  RejectState(S);
  S.Lifecycle := rlClosed;
  RejectState(S);
  S.Lifecycle := rlStarted;
  S.History[0] := NaN;
  RejectState(S);
  S.History[0] := 1;
  S.Offset := -1;
  RejectState(S);
  S.Offset := 3;
  RejectState(S);
  S.Offset := 0;
  S.UpFactor := 4;
  S.DownFactor := 6;
  try
    R := TPolyphaseResampler.FromState(S);
    Fail('accepted unreduced ratio');
  except on EDSPError do ; end;
  S := R.ExportState;
  AssertTrue((S.Lifecycle = rlFresh) and (S.UpFactor = 2) and (S.DownFactor = 3));
  SetLength(S.History, 47);
  RejectState(S);
  S := TPolyphaseResampler.Create(1, 1).ExportState;
  S.Lifecycle := rlStarted;
  RejectState(S);
end;

procedure TDSPCheckpointTest.TestZeroSignalAndClosure;
var
  R, Fresh: TPolyphaseResampler;
  S: TPolyphaseResamplerState;
  Zeros: TDoubleArray;
begin
  Fresh := TPolyphaseResampler.Create(2, 3);
  R := RoundTrip(Fresh);
  AssertTrue(R.ExportState.Lifecycle = rlFresh);
  SameBits(nil, R.Flush);
  R := RoundTrip(R);
  AssertTrue('closed flag', R.ExportState.Lifecycle = rlClosed);
  R.Reset;
  R.ProcessBlock(TDoubleArray.Create(0, 0, 0));
  R := RoundTrip(R);
  AssertTrue('zero signal pending tail', R.ExportState.Lifecycle = rlStarted);
  AssertEquals(32, Length(R.Flush));
  R.Reset;
  R.ProcessBlock(TDoubleArray.Create(3.0, 4.0));
  R.Flush;
  R := RoundTrip(R);
  S := R.ExportState;
  AssertTrue((S.Lifecycle = rlClosed) and (S.Offset = 0));
  SetLength(Zeros, 48);
  SameBits(Zeros, S.History);
  SameBits(nil, R.Flush);
  try
    R.ProcessBlock(nil);
    Fail('processed closed stream');
  except on EDSPError do ; end;
  try
    R.OutputCount(0);
    Fail('queried closed stream');
  except on EDSPError do ; end;
  R.Reset;
  SameBits(Fresh.ProcessBlock(TDoubleArray.Create(1)), R.ProcessBlock(TDoubleArray.Create(1)));
  SameBits(Fresh.Flush, R.Flush);
end;

procedure TDSPCheckpointTest.TestUnityAndReset;
var
  R: TPolyphaseResampler;
  S: TPolyphaseResamplerState;
  X: TDoubleArray;
  Bits: QWord;
begin
  X := TDoubleArray.Create(0, 1);
  Bits := QWord(1) shl 63;
  Move(Bits, X[0], SizeOf(Bits));
  R := TPolyphaseResampler.Create(7, 7);
  R.ProcessBlock(X);
  R := RoundTrip(R);
  S := R.ExportState;
  AssertTrue((S.Lifecycle = rlFresh) and (S.Offset = 0) and (Length(S.History) = 0));
  SameBits(X, R.ProcessBlock(X));
  SameBits(nil, R.Flush);
  R := RoundTrip(R);
  AssertTrue('closed flag', R.ExportState.Lifecycle = rlClosed);
  R.Reset;
  SameBits(X, R.ProcessBlock(X));
end;

procedure TDSPCheckpointTest.TestCascadeContinuation;
var
  F, G: TStreamingSOSFilter;
  R, T: TPolyphaseResampler;
  X, Expected, A, B, Y, Tail: TDoubleArray;
  Stream: TMemoryStream;
  I, Cut: Integer;
begin
  SetLength(X, 4801);
  for I := 0 to High(X) do X[I] := (I mod 31 - 15) / 16;
  F := TStreamingSOSFilter.Create(TDSPKit.DesignButterworthSOS(irLowPass, 4, 48000, 10000));
  Expected := TDSPKit.ResamplePolyphase(F.ProcessBlock(X), 2, 3);
  for Cut := 2400 to 2402 do
  begin
    F.Reset;
    R := TPolyphaseResampler.Create(2, 3);
    A := R.ProcessBlock(F.ProcessBlock(Copy(X, 0, Cut)));
    Stream := TMemoryStream.Create;
    try
      Stream.WriteByte(99);
      SaveStreamingSOS(Stream, F);
      SavePolyphaseResampler(Stream, R);
      AssertEquals(587, Stream.Size);
      Stream.Position := 1;
      G := LoadStreamingSOS(Stream, 14);
      T := LoadPolyphaseResampler(Stream, 48);
      AssertEquals(Stream.Size, Stream.Position);
    finally
      Stream.Free;
    end;
    SameBits(F.State, G.State);
    Y := G.ProcessBlock(Copy(X, Cut, Length(X)-Cut));
    SameBits(F.ProcessBlock(Copy(X, Cut, Length(X)-Cut)), Y);
    B := T.ProcessBlock(Y);
    SameBits(R.ProcessBlock(Y), B);
    AssertEquals(3201, Length(A) + Length(B));
    Tail := T.Flush;
    SameBits(R.Flush, Tail);
    AssertEquals(32, Length(Tail));
    SameBits(Expected, Concat(A, B, Tail));
  end;
end;

procedure TDSPCheckpointTest.TestCanonicalFixtures;
var
  Stream, Dest: TMemoryStream;
  Reader: TShortReader;
  F: TStreamingSOSFilter;
  R: TPolyphaseResampler;
  S: TPolyphaseResamplerState;
begin
  Stream := TMemoryStream.Create;
  Dest := TMemoryStream.Create;
  Reader := TShortReader.Create;
  try
    Stream.WriteBuffer(SOSCheckpoint, SizeOf(SOSCheckpoint));
    Stream.WriteBuffer(RateCheckpoint, SizeOf(RateCheckpoint));
    Stream.WriteByte(42);
    Stream.Position := 0;
    Reader.Source := Stream;
    F := LoadStreamingSOS(Reader, High(QWord));
    AssertEquals(2, F.SectionCount);
    AssertTrue('SOS section order', F.Coefficients[1].B1 = -0.75);
    AssertTrue('SOS delay order', F.State[1] = 0.0625);
    R := LoadPolyphaseResampler(Reader, High(QWord));
    S := R.ExportState;
    AssertEquals('restored phase', 2, S.Offset);
    AssertTrue('restored history', S.History[47] = 46/64);
    AssertEquals(42, Stream.ReadByte);
    SaveStreamingSOS(Dest, F);
    SavePolyphaseResampler(Dest, R);
    AssertEquals(Stream.Size - 1, Dest.Size);
    AssertTrue(CompareMem(Stream.Memory, Dest.Memory, Dest.Size));
  finally
    Reader.Free;
    Dest.Free;
    Stream.Free;
  end;
end;

procedure TDSPCheckpointTest.TestInvalidFixtures;
var
  Stream: TMemoryStream;
  procedure Reject(const Data; Count: Integer; SOS: Boolean;
    const Reason: string = 'invalid checkpoint');
  begin
    Stream.Clear;
    Stream.WriteBuffer(Data, Count);
    Stream.Position := 0;
    RejectObject(Stream, SOS, High(QWord), Reason);
  end;
begin
  Stream := TMemoryStream.Create;
  try
    Reject(UnstableSOS, SizeOf(UnstableSOS), True, 'unstable SOS');
    Reject(UnknownRecipe, SizeOf(UnknownRecipe), False);
    Reject(BadLifecycle, SizeOf(BadLifecycle), False);
    Reject(SOSCheckpoint, SizeOf(SOSCheckpoint)-1, True);
    Reject(RateCheckpoint, SizeOf(RateCheckpoint)-1, False);
    Reject(SOSCheckpoint, SizeOf(SOSCheckpoint), False);
    Reject(RateCheckpoint, SizeOf(RateCheckpoint), True);
    Stream.Position := 20;
    Stream.WriteByte(RateCheckpoint[20] xor 1);
    Stream.Position := 0;
    RejectObject(Stream, False, High(QWord), 'corrupt checksum');
  finally
    Stream.Free;
  end;
end;

procedure TDSPCheckpointTest.TestReadBudgets;
var
  Stream: TMemoryStream;
  procedure CheckLimit(SOS: Boolean; Cap: QWord; Expected: Integer);
  begin
    Stream.Position := 0;
    RejectObject(Stream, SOS, Cap);
    if SOS then AssertEquals('SOS read limit', Expected, Stream.Position)
    else AssertEquals('resampler read limit', Expected, Stream.Position);
  end;
begin
  Stream := TMemoryStream.Create;
  try
    Stream.WriteBuffer(SOSCheckpoint, SizeOf(SOSCheckpoint));
    CheckLimit(True, 0, 0);
    CheckLimit(True, 13, 24);
    Stream.Position := 12;
    Stream.WriteQWord(High(QWord));
    CheckLimit(True, High(QWord), 24);
    Stream.Clear;
    Stream.WriteBuffer(RateCheckpoint, SizeOf(RateCheckpoint));
    CheckLimit(False, 0, 0);
    CheckLimit(False, 47, 24);
    Stream.Position := 12;
    Stream.WriteQWord(131107);
    CheckLimit(False, High(QWord), 24);
  finally
    Stream.Free;
  end;
end;

procedure TDSPCheckpointTest.TestInvalidSavesAndStreamErrors;
var
  Dest: TMemoryStream;
  Broken: TShortReader;
begin
  Dest := TMemoryStream.Create;
  Broken := TShortReader.Create;
  try
    try
      SaveStreamingSOS(Dest, Default(TStreamingSOSFilter));
      Fail('uninitialized SOS');
    except on EModelInterchangeError do ; end;
    try
      SavePolyphaseResampler(Dest, Default(TPolyphaseResampler));
      Fail('uninitialized converter');
    except on EModelInterchangeError do ; end;
    AssertEquals(0, Dest.Size);
    try
      LoadStreamingSOS(Broken);
      Fail('read error lost');
    except on EReadError do ; end;
    try
      SavePolyphaseResampler(Broken, TPolyphaseResampler.Create(1, 1));
      Fail('write error lost');
    except on EWriteError do ; end;
  finally
    Broken.Free;
    Dest.Free;
  end;
end;

initialization
  RegisterTest(TDSPCheckpointTest);
end.
