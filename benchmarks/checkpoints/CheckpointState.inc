{ Only included in a private build of EngineeringLib.DSP. }
{$ifdef PROBE_INTERFACE}
type
  TConverterState = record
    P, Q, Offset: SizeInt;
    Mode: Byte; { 0 fresh, 1 active, 2 closed }
    History: TDoubleArray;
  end;

function Snapshot(const R: TPolyphaseResampler): TConverterState;
function FromSnapshot(const S: TConverterState): TPolyphaseResampler;

{$else}
function Snapshot(const R: TPolyphaseResampler): TConverterState;
var
  I, J: SizeInt;
begin
  R.RequireInitialized;
  Result := Default(TConverterState);
  Result.P := R.FUp;
  Result.Q := R.FDown;
  SetLength(Result.History, Length(R.FHistory));
  if R.FClosed then Result.Mode := 2
  else if R.FStarted then
  begin
    Result.Mode := 1;
    Result.Offset := R.FOffset;
    J := R.FNext;
    for I := 0 to High(Result.History) do
    begin
      Result.History[I] := R.FHistory[J];
      Inc(J);
      if J = Length(R.FHistory) then J := 0;
    end;
  end;
end;

function FromSnapshot(const S: TConverterState): TPolyphaseResampler;
var
  I: SizeInt;
  Bits: QWord;
begin
  Result := TPolyphaseResampler.Create(S.P, S.Q);
  if (S.P <> Result.FUp) or (S.Q <> Result.FDown) or
     (Length(S.History) <> Length(Result.FHistory)) or
     (S.Offset < 0) or (S.Offset >= S.Q) or (S.Mode > 2) or
     ((S.Mode <> 1) and (S.Offset <> 0)) or
     ((S.Mode = 1) and (S.P = S.Q)) then
    raise EDSPError.Create('Invalid converter state');
  RequireFinite(S.History, 'FromSnapshot');
  if S.Mode <> 1 then
    for I := 0 to High(S.History) do
    begin
      Move(S.History[I], Bits, SizeOf(Bits));
      if Bits <> 0 then raise EDSPError.Create('Expected zero history');
    end;
  Result.FStarted := S.Mode = 1;
  Result.FClosed := S.Mode = 2;
  Result.FOffset := S.Offset;
  { Create initialized FNext to zero. Input history is oldest first. }
  if Result.FStarted then Result.FHistory := Copy(S.History);
end;
{$endif}
