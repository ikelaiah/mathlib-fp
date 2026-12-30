{ Only included in a private build of InterchangeLib.Models. }
{$ifdef PROBE_INTERFACE}
procedure SaveStreamingSOS(const Stream: TStream; const Model: TStreamingSOSFilter);
function LoadStreamingSOS(const Stream: TStream;
  const MaxElements: QWord = DEFAULT_MAX_MODEL_ELEMENTS): TStreamingSOSFilter;
procedure SavePolyphaseResampler(const Stream: TStream; const Model: TPolyphaseResampler);
function LoadPolyphaseResampler(const Stream: TStream;
  const MaxElements: QWord = DEFAULT_MAX_MODEL_ELEMENTS): TPolyphaseResampler;

{$else}
const
  MaxSections = (High(Integer) - 8) div 56;
  MaxHistory = 16384;

procedure RequireModel(Valid: Boolean; const Detail: string);
begin
  if not Valid then raise EModelInterchangeError.Create(Detail);
end;

procedure SaveStreamingSOS(const Stream: TStream; const Model: TStreamingSOSFilter);
var
  C: TSOSCoefficients;
  Z: TDoubleArray;
  B: TBytes;
  I, Pos: Integer;

  procedure PutValue(Value: Double);
  var
    Bits: QWord;
  begin
    RequireModel(Finite(Value), 'Nonfinite section or delay');
    Move(Value, Bits, SizeOf(Bits));
    PutUInt64(B, Pos, Bits);
    Inc(Pos, 8);
  end;

begin
  RequireModel((Model.SectionCount > 0) and (Model.SectionCount <= MaxSections),
    'Invalid section count');
  C := Model.Coefficients;
  Z := Model.State;
  RequireModel(Length(Z) = 2 * Length(C), 'Invalid state size');
  { Sections are immutable and validated by the constructor. }
  SetLength(B, 8 + 56 * Length(C));
  PutUInt64(B, 0, Length(C));
  Pos := 8;
  for I := 0 to High(C) do
  begin
    PutValue(C[I].B0);
    PutValue(C[I].B1);
    PutValue(C[I].B2);
    PutValue(C[I].A1);
    PutValue(C[I].A2);
    PutValue(Z[2*I]);
    PutValue(Z[2*I+1]);
  end;
  WriteEnvelope(Stream, mkStreamingSOS, B);
end;

function LoadStreamingSOS(const Stream: TStream; const MaxElements: QWord): TStreamingSOSFilter;
var
  C: TSOSCoefficients;
  Z: TDoubleArray;
  B: TBytes;
  I, Pos: Integer;
  N, Limit: QWord;
begin
  Limit := MaxElements div 7;
  RequireModel(Limit > 0, 'Insufficient SOS budget');
  if Limit > MaxSections then Limit := MaxSections;
  B := ReadEnvelope(Stream, mkStreamingSOS, 8 + 56 * Limit);
  Pos := 0;
  N := ReadUInt64(B, Pos);
  RequireModel((N > 0) and (N <= Limit), 'Invalid section count');
  RequireModel(8 + 56 * N = QWord(Length(B)), 'Wrong SOS payload length');
  SetLength(C, SizeInt(N));
  SetLength(Z, 2 * SizeInt(N));
  for I := 0 to High(C) do
  begin
    C[I].B0 := ReadDouble(B, Pos);
    C[I].B1 := ReadDouble(B, Pos);
    C[I].B2 := ReadDouble(B, Pos);
    C[I].A1 := ReadDouble(B, Pos);
    C[I].A2 := ReadDouble(B, Pos);
    Z[2*I] := ReadDouble(B, Pos);
    Z[2*I+1] := ReadDouble(B, Pos);
  end;
  RequireEnd(B, Pos);
  try
    Result := TStreamingSOSFilter.Create(C);
    Result.RestoreState(Z);
  except
    on E: EDSPError do raise EModelInterchangeError.Create(E.Message);
  end;
end;

procedure SavePolyphaseResampler(const Stream: TStream; const Model: TPolyphaseResampler);
var
  B: TBytes;
  S: TConverterState;
begin
  try
    S := Snapshot(Model);
  except
    on E: EDSPError do raise EModelInterchangeError.Create(E.Message);
  end;
  SetLength(B, 26);
  B[0] := 1;
  B[1] := S.Mode;
  PutUInt64(B, 2, S.P);
  PutUInt64(B, 10, S.Q);
  PutUInt64(B, 18, S.Offset);
  AppendVector(B, S.History);
  WriteEnvelope(Stream, mkResampler, B);
end;

function LoadPolyphaseResampler(const Stream: TStream;
  const MaxElements: QWord): TPolyphaseResampler;
var
  B: TBytes;
  S: TConverterState;
  P, Q, Offset, Limit: QWord;
  Pos, H: Integer;
begin
  RequireModel(MaxElements > 0, 'Zero history budget');
  Limit := MaxElements;
  if Limit > MaxHistory then Limit := MaxHistory;
  B := ReadEnvelope(Stream, mkResampler, 34 + 8 * Limit);
  RequireModel(Length(B) >= 34, 'Truncated resampler');
  RequireModel(B[0] = 1, 'Unknown filter revision');
  S.Mode := B[1];
  Pos := 2;
  P := ReadUInt64(B, Pos);
  Q := ReadUInt64(B, Pos);
  Offset := ReadUInt64(B, Pos);
  RequireModel((P > 0) and (Q > 0) and (P <= 512) and (Q <= 512)
    and (Offset < Q), 'Invalid ratio or phase');
  S.P := SizeInt(P);
  S.Q := SizeInt(Q);
  S.Offset := SizeInt(Offset);
  if P = Q then H := 0 else H := 32 * Max(S.P, S.Q) div S.P;
  RequireModel((Length(B) = 34 + 8*H) and (GetUInt64(B, Pos) = QWord(H)),
    'Wrong history size');
  S.History := ReadVector(B, Pos, Limit);
  RequireEnd(B, Pos);
  try
    Result := FromSnapshot(S);
  except
    on E: EDSPError do raise EModelInterchangeError.Create(E.Message);
  end;
end;
{$endif}
