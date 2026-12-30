unit BenchmarkAllocations;

{$mode objfpc}{$H+}{$J-}

interface

{ Single-threaded benchmark programs only. Pair the hooks in try/finally. }
procedure BeginAllocationCount(TrackPeak: Boolean = False);
procedure EndAllocationCount;
function AllocationCalls: QWord;
{ Incremental live heap at allocation boundaries, when TrackPeak is enabled. }
function PeakExtraBytes: PtrUInt;

implementation

var
  PreviousMemoryManager: TMemoryManager;
  CountAllocations: Boolean = False;
  Calls: QWord = 0;
  SampleHeap: Boolean = False;
  Base, Peak: PtrUInt;

procedure RecordAllocation; inline;
var
  Live: PtrUInt;
begin
  if not CountAllocations then Exit;
  Inc(Calls);
  if SampleHeap then
  begin
    Live := GetFPCHeapStatus.CurrHeapUsed;
    if Live > Peak then Peak := Live;
  end;
end;

function CountedGetMem(Size: PtrUInt): Pointer;
begin
  Result := PreviousMemoryManager.Getmem(Size);
  RecordAllocation;
end;

function CountedAllocMem(Size: PtrUInt): Pointer;
begin
  Result := PreviousMemoryManager.AllocMem(Size);
  RecordAllocation;
end;

function CountedReAllocMem(var P: Pointer; Size: PtrUInt): Pointer;
begin
  Result := PreviousMemoryManager.ReAllocMem(P, Size);
  RecordAllocation;
end;

procedure BeginAllocationCount(TrackPeak: Boolean);
var
  Manager: TMemoryManager;
begin
  GetMemoryManager(PreviousMemoryManager);
  Manager := PreviousMemoryManager;
  Manager.Getmem := @CountedGetMem;
  Manager.AllocMem := @CountedAllocMem;
  Manager.ReAllocMem := @CountedReAllocMem;
  Calls := 0;
  SampleHeap := TrackPeak;
  if SampleHeap then Base := GetFPCHeapStatus.CurrHeapUsed;
  Peak := Base;
  SetMemoryManager(Manager);
  CountAllocations := True;
end;

procedure EndAllocationCount;
begin
  CountAllocations := False;
  SetMemoryManager(PreviousMemoryManager);
end;

function AllocationCalls: QWord;
begin
  Result := Calls;
end;

function PeakExtraBytes: PtrUInt;
begin
  Result := Peak - Base;
end;

end.
