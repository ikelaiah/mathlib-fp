unit BenchmarkAllocations;

{$mode objfpc}{$H+}{$J-}

interface

{ Single-threaded benchmark programs only. Pair the hooks in try/finally. }
procedure BeginAllocationCount;
procedure EndAllocationCount;
function AllocationCalls: QWord;

implementation

var
  PreviousMemoryManager: TMemoryManager;
  CountAllocations: Boolean = False;
  Calls: QWord = 0;

function CountedGetMem(Size: PtrUInt): Pointer;
begin
  if CountAllocations then Inc(Calls);
  Result := PreviousMemoryManager.Getmem(Size);
end;

function CountedAllocMem(Size: PtrUInt): Pointer;
begin
  if CountAllocations then Inc(Calls);
  Result := PreviousMemoryManager.AllocMem(Size);
end;

function CountedReAllocMem(var P: Pointer; Size: PtrUInt): Pointer;
begin
  if CountAllocations then Inc(Calls);
  Result := PreviousMemoryManager.ReAllocMem(P, Size);
end;

procedure BeginAllocationCount;
var
  Manager: TMemoryManager;
begin
  GetMemoryManager(PreviousMemoryManager);
  Manager := PreviousMemoryManager;
  Manager.Getmem := @CountedGetMem;
  Manager.AllocMem := @CountedAllocMem;
  Manager.ReAllocMem := @CountedReAllocMem;
  Calls := 0;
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

end.
