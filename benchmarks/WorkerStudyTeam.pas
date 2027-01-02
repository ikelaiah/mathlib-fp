unit WorkerStudyTeam;

{ Phase 1 only. One dispatching owner, one outstanding synchronous job.
  Each helper has its own auto-reset wake/completion pair. }
{$mode objfpc}{$H+}{$J-}

interface

uses SysUtils;

type
  EStudyCancelled = class(Exception);
  TStudyTask = procedure(Context: Pointer; Index: SizeInt);
  TStudyTeam = class
  private
    type
      TSlot = record
        Team: TStudyTeam;
        Index: SizeInt;
        Wake, Done: PRTLEvent;
        Thread: TThreadID;
        Failure: TObject;
      end;
      PSlot = ^TSlot;
    var
      Slots: array of TSlot;
      Task: TStudyTask;
      Data: Pointer;
      Stopping: Boolean;
      CancelFlag: LongInt;
      Completed: SizeInt;
    procedure Run(Index: SizeInt);
    class function Helper(P: Pointer): PtrInt; static;
  public
    constructor Create(Count: SizeInt; FailAt: SizeInt = -1);
    destructor Destroy; override;
    procedure Dispatch(Count: SizeInt; Work: TStudyTask; Context: Pointer);
    procedure Cancel;
    function Cancelled: Boolean;
    property Dispatches: SizeInt read Completed;
  end;

threadvar
  ActiveTeam: TStudyTeam;
var
  LiveHelpers: LongInt;

implementation

class function TStudyTeam.Helper(P: Pointer): PtrInt;
var
  Slot: PSlot;
begin
  Slot := PSlot(P);
  InterlockedIncrement(LiveHelpers);
  try
    RTLEventSetEvent(Slot^.Done);  { ready }
    repeat
      RTLEventWaitFor(Slot^.Wake);
      if Slot^.Team.Stopping then Break;
      Slot^.Team.Run(Slot^.Index);
      RTLEventSetEvent(Slot^.Done);
    until False;
  finally
    InterlockedDecrement(LiveHelpers);
  end;
  Result := 0;
end;

constructor TStudyTeam.Create(Count: SizeInt; FailAt: SizeInt);
var
  I: SizeInt;
begin
  inherited Create;
  if (Count < 1) or (Count > 8) then
    raise ERangeError.Create('Study team size outside 1..8');
  SetLength(Slots, Count);
  for I := 1 to Count - 1 do
    with Slots[I] do
    begin
      Team := Self;
      Index := I;
      Wake := RTLEventCreate;
      Done := RTLEventCreate;
      if (Wake = nil) or (Done = nil) or (I = FailAt) then
        raise Exception.Create('Cannot prepare helper');
      Thread := BeginThread(@Helper, @Slots[I]);
      if Thread = 0 then raise Exception.Create('Cannot start helper');
    end;
  for I := 1 to Count - 1 do RTLEventWaitFor(Slots[I].Done);
end;

destructor TStudyTeam.Destroy;
var
  I: SizeInt;
begin
  Stopping := True;
  for I := 1 to High(Slots) do
    if Slots[I].Thread <> 0 then RTLEventSetEvent(Slots[I].Wake);
  for I := 1 to High(Slots) do
    with Slots[I] do
    begin
      if Thread <> 0 then
      begin
        WaitForThreadTerminate(Thread, 0);
        CloseThread(Thread);
      end;
      if Wake <> nil then RTLEventDestroy(Wake);
      if Done <> nil then RTLEventDestroy(Done);
    end;
  inherited Destroy;
end;

procedure TStudyTeam.Cancel;
begin
  InterlockedExchange(CancelFlag, 1);
end;

function TStudyTeam.Cancelled: Boolean;
begin
  Result := InterlockedCompareExchange(CancelFlag, 0, 0) <> 0;
end;

procedure TStudyTeam.Run(Index: SizeInt);
begin
  try
    if not Cancelled then Task(Data, Index);
  except
    Slots[Index].Failure := TObject(AcquireExceptionObject);
  end;
end;

procedure TStudyTeam.Dispatch(Count: SizeInt; Work: TStudyTask; Context: Pointer);
var
  I: SizeInt;
  First: TObject;
  WasCancelled: Boolean;
begin
  if (Count < 1) or (Count > Length(Slots)) then
    raise ERangeError.Create('Invalid active count');
  if Assigned(Task) then raise Exception.Create('Nested dispatch');
  Task := Work;
  Data := Context;
  for I := 1 to Count - 1 do RTLEventSetEvent(Slots[I].Wake);
  Run(0);
  { Never return a borrowed context or raise while a helper still uses it. }
  for I := 1 to Count - 1 do RTLEventWaitFor(Slots[I].Done);
  Task := nil;
  Data := nil;
  WasCancelled := InterlockedExchange(CancelFlag, 0) <> 0;
  First := nil;
  for I := 0 to Count - 1 do
    if Slots[I].Failure <> nil then
    begin
      if First = nil then First := Slots[I].Failure
      else Slots[I].Failure.Free;
      Slots[I].Failure := nil;
    end;
  if First <> nil then raise First;
  if WasCancelled then raise EStudyCancelled.Create('Study cancelled');
  Inc(Completed);
end;

end.
