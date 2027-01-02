program WorkerReuse;

{$mode objfpc}{$H+}{$J-}

uses
  {$ifdef windows}Windows,{$else}cthreads, BaseUnix, Linux,{$endif}
  SysUtils, Math, AlgebraLib.DenseMatrices, AlgebraLib.DenseKernels,
  SimdDoublePrototype, WorkerStudyTeam;

const
  Build = {$ifdef MFP_DENSE_AVX2}'avx2'{$else}'portable'{$endif};

{$i SimdDoubleCommon.inc}

procedure Check(OK: Boolean; const MessageText: string);
begin
  if not OK then raise Exception.Create(MessageText);
end;

type
  TFixture = record
    A, B, Ref: TMatrix;
  end;

procedure Prepare(out F: TFixture; M, K, N, Pair: SizeInt);
begin
  F.A := TDenseDoubleMatrix.Zeros(M, K);
  F.B := TDenseDoubleMatrix.Zeros(K, N);
  F.Ref := TDenseDoubleMatrix.Zeros(M, N);
  Fill(F.A, F.B);
  if Pair = 1 then F.B[0, 0] := -2;
  MultiplyInto(F.A, F.B, F.Ref);
end;

type
  TPath = (Serial, Fresh, Reused);

procedure Measure(M, K, N, Requested, Run: Integer);
var
  Inputs: array[0..1] of TFixture;
  C: TMatrix;
  Team: TStudyTeam;
  Times: array[0..7, TPath] of Double;
  Start, Stop: Int64;
  Setup, Teardown: Double;
  Active, Sample, Slot: Integer;
  Kind: TPath;
begin
  Prepare(Inputs[0], M, K, N, 0);
  Prepare(Inputs[1], M, K, N, 1);
  C := TDenseDoubleMatrix.Zeros(M, N);
  Active := EffectiveMultiplyWorkers(M, K, N, Requested);
  Start := Tick;
  Team := TStudyTeam.Create(Requested);
  Setup := (Tick - Start) * 1000.0 / Frequency;
  try
    for Sample := 0 to 7 do
      with Inputs[Sample mod 2] do
        for Slot := 0 to 2 do
        begin
          Kind := TPath((Slot + Sample + Run) mod 3);
          FillChar(C.DataPointer^, M * N * SizeOf(Double), $FF);
          if Kind = Reused then ActiveTeam := Team;
          Start := Tick;
          case Kind of
            Serial: MultiplyBlockedInto(A, B, C);
            Fresh, Reused: MultiplyParallelInto(A, B, C, Requested);
          end;
          Stop := Tick;
          ActiveTeam := nil;
          Times[Sample, Kind] := (Stop - Start) * 1000.0 / Frequency;
          EqualBits(Ref, C, 'worker study');
        end;
    Check(Team.Dispatches = 8 * Ord(Active > 1), 'dispatch mismatch');
  finally
    ActiveTeam := nil;
    Start := Tick;
    Team.Free;
    Teardown := (Tick - Start) * 1000.0 / Frequency;
  end;
  Check(LiveHelpers = 0, 'surviving helper');
  for Sample := 0 to 7 do
  begin
    Write(Build, ',', Run, ',', M, 'x', K, 'x', N, ',', Requested, ',',
      Active, ',', Sample);
    for Kind := Low(TPath) to High(TPath) do Write(',', Times[Sample, Kind]:0:6);
    if Sample = 0 then WriteLn(',', Setup:0:6, ',', Teardown:0:6)
    else WriteLn(',,');
  end;
end;

type
  TProbe = record
    Team: TStudyTeam;
    Ready: PRTLEvent;
    Hits: array[0..7] of Integer;
    Finished: LongInt;
  end;
  PProbe = ^TProbe;

procedure CountHits(Context: Pointer; Index: SizeInt);
begin
  Inc(PProbe(Context)^.Hits[Index]);
end;

procedure StopDuringWork(Context: Pointer; Index: SizeInt);
begin
  with PProbe(Context)^ do
    if Index = 0 then
    begin
      RTLEventWaitFor(Ready);
      Team.Cancel;
    end
    else
    begin
      RTLEventSetEvent(Ready);
      while not Team.Cancelled do Sleep(1);
      InterlockedIncrement(Finished);
    end;
end;

procedure RaiseInHelpers(Context: Pointer; Index: SizeInt);
begin
  InterlockedIncrement(PProbe(Context)^.Finished);
  if Index > 0 then raise Exception.CreateFmt('helper %d', [Index]);
end;

procedure TestLifecycle;
var
  P: TProbe;
  I, J: SizeInt;
begin
  for I := 1 to 7 do
  begin
    try
      TStudyTeam.Create(8, I).Free;
      Check(False, 'missing startup failure');
    except
      on E: Exception do if E.Message <> 'Cannot prepare helper' then raise;
    end;
    Check(LiveHelpers = 0, 'partial startup leaked helpers');
  end;
  P := Default(TProbe);
  P.Team := TStudyTeam.Create(8);
  try
    P.Ready := RTLEventCreate;
    try
      Check(LiveHelpers = 7, 'missing helpers');
      P.Team.Cancel;
      try
        P.Team.Dispatch(8, @CountHits, @P);
        Check(False, 'ignored pre-cancellation');
      except
        on EStudyCancelled do ;
      end;
      for I := 0 to 7 do Check(P.Hits[I] = 0, 'cancelled work ran');
      try
        P.Team.Dispatch(2, @StopDuringWork, @P);
        Check(False, 'ignored running cancellation');
      except
        on EStudyCancelled do ;
      end;
      Check(P.Finished = 1, 'returned before cancellation completed');
      for I := 1 to 32 do
      begin
        P.Finished := 0;
        try
          P.Team.Dispatch(8, @RaiseInHelpers, @P);
          Check(False, 'missing exception');
        except
          on E: Exception do if E.Message <> 'helper 1' then raise;
        end;
        Check(P.Finished = 8, 'returned before all partitions completed');
        for J := 1 to 8 do P.Team.Dispatch(J, @CountHits, @P);
      end;
      for I := 0 to 7 do Check(P.Hits[I] = (8 - I) * 32, 'lost or stale job');
    finally
      RTLEventDestroy(P.Ready);
    end;
  finally
    P.Team.Free;
  end;
  Check(LiveHelpers = 0, 'shutdown leaked helpers');
end;

procedure TestProducts;
const
  Modes: array[0..3] of TFPURoundingMode = (rmNearest, rmDown, rmUp, rmTruncate);
var
  F: TFixture;
  C: TMatrix;
  Old: TFPURoundingMode;
  I: Integer;
begin
  Old := GetRoundMode;
  ActiveTeam := TStudyTeam.Create(8);
  try
    Prepare(F, 127, 129, 65, 0);
    C := TDenseDoubleMatrix.Zeros(127, 65);
    for I := 0 to 15 do
    begin
      SetRoundMode(Modes[(I + I div 4) mod 4]);
      MultiplyInto(F.A, F.B, F.Ref);
      FillChar(C.DataPointer^, 127 * 65 * SizeOf(Double), $FF);
      MultiplyParallelInto(F.A, F.B, C, 1 shl (I mod 4));
      EqualBits(F.Ref, C, 'rounding');
      Check(GetRoundMode = Modes[(I + I div 4) mod 4], 'caller mode changed');
    end;
    Check(ActiveTeam.Dispatches = 12, 'active count');
    ActiveTeam.Cancel;
    try
      MultiplyParallelInto(F.A, F.B, C, 8);
      Check(False, 'cancelled product completed');
    except
      on EStudyCancelled do ;
    end;
    Prepare(F, 128, 128, 128, 1);
    MultiplyParallelInto(F.A, F.B, F.A, 8);
    EqualBits(F.Ref, F.A, 'alias after cancellation');
  finally
    SetRoundMode(Old);
    FreeAndNil(ActiveTeam);
  end;
  Check(LiveHelpers = 0, 'product helper leaked');
end;

var
  Run, I, W: Integer;
begin
  {$ifdef windows}
  QueryPerformanceFrequency(Frequency);
  {$else}
  Frequency := 1000000000;
  {$endif}
  {$ifdef MFP_DENSE_AVX2}
  Check(QuadAvailable, 'native AVX2 required');
  {$endif}
  Run := StrToInt(ParamStr(1));
  if Run = 0 then
  begin
    TestLifecycle;
    TestProducts;
    WriteLn('PASS ', Build, ' lifecycle, failures, cancellation, rounding, alias');
    Exit;
  end;
  for I := 0 to 3 do
  begin
    W := 1 shl ((I + Run) mod 4);
    Measure(32, 32, 32, W, Run);
    Measure(64, 64, 64, W, Run);
    Measure(127, 129, 65, W, Run);
    Measure(128, 128, 128, W, Run);
    Measure(256, 256, 256, W, Run);
  end;
end.
