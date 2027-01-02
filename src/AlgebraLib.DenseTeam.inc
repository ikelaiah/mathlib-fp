{ One synchronous product at a time. Slots borrow the caller's context
  only until the completion barrier. No global pool or job queue. }
const
  tpIdle = 0;
  tpRunning = 1;
  tpCancelled = 2;
  tpPublishing = 3;

type
  TDoubleTeamState = class;
  TDoubleTeamSlot = record
    State: TDoubleTeamState;
    Part: TRowPartition;
    Wake, Done: PRTLEvent;
  end;
  PDoubleTeamSlot = ^TDoubleTeamSlot;

  TDoubleTeamState = class
  private
    Owner: TDenseDoubleTeam;
    Slots: array of TDoubleTeamSlot;
    Stopping: Boolean;
    procedure Run(const Part: PRowPartition);
  public
    constructor Create(Team: TDenseDoubleTeam);
    destructor Destroy; override;
    procedure Execute(var Product: TDoubleMultiplyContext; Count: SizeInt);
  end;

procedure TDoubleTeamState.Run(const Part: PRowPartition);
var
  First, Limit: SizeInt;
begin
  try
    if Part^.Started then LoadCallerFPUState(Part);
    First := Part^.RowStart;
    while First < Part^.RowEnd do
    begin
      if InterlockedCompareExchange(Owner.FPhase, tpRunning, tpRunning) <> tpRunning then
        Break;
      { Limit uninterruptible work without splitting any inner sum. }
      Limit := First + Min(Part^.RowEnd - First, DENSE_MULTIPLY_BLOCK_SIZE);
      DoubleRowsKernel(Part^.Context, First, Limit);
      First := Limit;
    end;
  except
    Part^.Failure := TObject(AcquireExceptionObject);
  end;
end;

function DoubleTeamThread(Parameter: Pointer): PtrInt;
var
  Slot: PDoubleTeamSlot;
begin
  Slot := PDoubleTeamSlot(Parameter);
  RTLEventSetEvent(Slot^.Done);
  repeat
    RTLEventWaitFor(Slot^.Wake);
    if Slot^.State.Stopping then Break;
    Slot^.State.Run(@Slot^.Part);
    RTLEventSetEvent(Slot^.Done);
  until False;
  Result := 0;
end;

constructor TDoubleTeamState.Create(Team: TDenseDoubleTeam);
var
  I: SizeInt;
begin
  inherited Create;
  Owner := Team;
  SetLength(Slots, Owner.WorkerCount);
  for I := 1 to High(Slots) do
    with Slots[I] do
    begin
      State := Self;
      Wake := RTLEventCreate;
      Done := RTLEventCreate;
      if (Wake = nil) or (Done = nil) then
        raise EDenseMatrixError.Create('Cannot allocate Double team events');
      Part.ThreadId := BeginThread(@DoubleTeamThread, @Slots[I]);
      Part.Started := Part.ThreadId <> TThreadID(0);
      if not Part.Started then
        raise EDenseMatrixError.Create('Cannot start Double team worker');
    end;
  for I := 1 to High(Slots) do RTLEventWaitFor(Slots[I].Done);
end;

destructor TDoubleTeamState.Destroy;
var
  I: SizeInt;
begin
  { Also handles a partially constructed team. }
  Stopping := True;
  for I := 1 to High(Slots) do
    if Slots[I].Part.Started then RTLEventSetEvent(Slots[I].Wake);
  for I := 1 to High(Slots) do
    with Slots[I] do
    begin
      if Part.Started then
      begin
        WaitForThreadTerminate(Part.ThreadId, 0);
        CloseThread(Part.ThreadId);
      end;
      if Wake <> nil then RTLEventDestroy(Wake);
      if Done <> nil then RTLEventDestroy(Done);
    end;
  inherited Destroy;
end;

procedure TDoubleTeamState.Execute(var Product: TDoubleMultiplyContext; Count: SizeInt);
var
  I, Base, Extra, Rows: SizeInt;
  FirstFailure: TObject;
begin
  Rows := Product.A.Rows;
  Base := Rows div Count;
  Extra := Rows mod Count;
  for I := 0 to Count - 1 do
    with Slots[I].Part do
    begin
      Slots[I].Part.Context := @Product;
      RowStart := I * Base + Min(I, Extra);
      RowEnd := RowStart + Base + Ord(I < Extra);
      {$if defined(CPUX86_64) or defined(CPUI386)}
      ControlWord := Get8087CW;
      {$endif}
      {$ifdef CPUX86_64}
      MXCSR := GetMXCSR;
      {$endif}
    end;
  for I := 1 to Count - 1 do RTLEventSetEvent(Slots[I].Wake);
  Run(@Slots[0].Part);
  for I := 1 to Count - 1 do RTLEventWaitFor(Slots[I].Done);
  FirstFailure := nil;
  for I := 0 to Count - 1 do
    with Slots[I].Part do
    begin
      Slots[I].Part.Context := nil;
      if Failure <> nil then
      begin
        if FirstFailure = nil then FirstFailure := Failure
        else Failure.Free;
        Failure := nil;
      end;
    end;
  if FirstFailure <> nil then raise FirstFailure;
end;

constructor TDenseDoubleTeam.Create(const Workers: SizeInt);
begin
  inherited Create;
  RequireWorkerCount(Workers, 'TDenseDoubleTeam.Create');
  if DenseThreadingAvailable then FWorkerCount := Workers
  else FWorkerCount := 1;
  FState := TDoubleTeamState.Create(Self);
end;

destructor TDenseDoubleTeam.Destroy;
begin
  FState.Free;
  inherited Destroy;
end;

function TDenseDoubleTeam.Cancel: Boolean;
begin
  Result := InterlockedCompareExchange(FPhase, tpCancelled, tpRunning) = tpRunning;
end;
