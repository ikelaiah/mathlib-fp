{ Each profile starts in its own process. MaxHeapUsed is the cumulative
  high-water mark at each stage, not a sum of stage-specific peaks. }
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

procedure Measure(const Mode: string; Blocks: Integer);
var
  F: {$ifdef PUBLIC_API}TPolyphaseResampler{$else}TProbe{$endif};
  X, Y: TDoubleArray;
  I: Integer;
  Frequency, Start, Elapsed: Int64;
  Baseline, Live, SetupPeak, BlockPeak, FinalPeak: PtrUInt;
  SetupCalls, ProcessCalls, FlushCalls: QWord;
  SetupTime, BlockTime, FlushTime: Double;
begin
  Check((Mode = 'measure') and (Blocks > 0), 'measurement arguments');
  {$ifdef windows}
  QueryPerformanceFrequency(Frequency);
  {$else}
  Frequency := 1000000000;
  {$endif}
  SetLength(X, 192);
  for I := 0 to High(X) do X[I] := Sin(I * 0.2);
  Baseline := GetFPCHeapStatus.CurrHeapUsed;
  BeginAllocationCount;
  try
    Start := Tick;
    F := {$ifdef PUBLIC_API}TPolyphaseResampler{$else}TProbe{$endif}.Create(2, 3);
    Elapsed := Tick - Start;
  finally
    EndAllocationCount;
  end;
  SetupTime := 1e9 * Elapsed / Frequency;
  SetupCalls := AllocationCalls;
  Live := GetFPCHeapStatus.CurrHeapUsed;
  SetupPeak := GetFPCHeapStatus.MaxHeapUsed;
  {$ifdef PUBLIC_API}
  Check(Live - Baseline <= (97 + 48) * 8 + 256, 'storage bound including allocator overhead');
  {$else}
  Check(F.Payload = (97 + 48) * 8, 'storage bound');
  {$endif}
  BeginAllocationCount;
  try
    Start := Tick;
    for I := 1 to Blocks do
    begin
      Y := F.{$ifdef PUBLIC_API}ProcessBlock{$else}Process{$endif}(X);
      Check(Length(Y) = 128, 'profile count');
      Y := nil;
    end;
    Elapsed := Tick - Start;
  finally
    EndAllocationCount;
  end;
  BlockTime := 1e9 * Elapsed / Frequency / Blocks / 128;
  ProcessCalls := AllocationCalls;
  BlockPeak := GetFPCHeapStatus.MaxHeapUsed;
  Check(GetFPCHeapStatus.CurrHeapUsed = Live, 'retained heap grew');
  BeginAllocationCount;
  try
    Start := Tick;
    Y := F.Flush;
    Elapsed := Tick - Start;
  finally
    EndAllocationCount;
  end;
  Check(Length(Y) = 32, 'profile tail');
  FinalPeak := GetFPCHeapStatus.MaxHeapUsed;
  FlushTime := 1e9 * Elapsed / Frequency / Length(Y);
  FlushCalls := AllocationCalls;
  WriteLn('blocks=', Blocks, ' payload=', (97 + 48) * 8, ' live=', Live - Baseline,
    ' peak=', SetupPeak - Baseline, '/', BlockPeak - Baseline, '/', FinalPeak - Baseline,
    ' alloc=', SetupCalls, '/', ProcessCalls, '/', FlushCalls,
    ' ns=', SetupTime:0:1, '/', BlockTime:0:1, '/', FlushTime:0:1);
end;
