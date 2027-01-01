program VectorValidation;

{$mode objfpc}{$H+}{$J-}
{$asmmode intel}

{ x86 only. Compare classifications, traps and sticky flags without passing
  signaling NaNs through a floating-point return value or a text parser. }
uses
  SysUtils, Math;

const
  ExponentMask = QWord($7ff0000000000000);
  FractionMask = QWord($000fffffffffffff);
  Fractions: array[0..4] of QWord = (0, 1, $7ffffffffffff, $8000000000000, FractionMask);
type
  TProbe = (RTLPair, ExponentBits, Guarded);
  TObservation = record
    Outcome: string;
    Flags: Cardinal;
  end;

function Flags: Cardinal;
var
  Status: Word;
begin
  asm
    fwait
    fnstsw Status
  end;
  Result := (Status and $3f) or ((GetMXCSR and $3f) shl 8);
end;

procedure ResetFlags;
begin
  ClearExceptions(False);
  SetMXCSR(GetMXCSR and not Cardinal($3f));
end;

function Observe(const Value: Double; Probe: TProbe): TObservation;
var
  Bits, Exponent: QWord;
  Bad: Boolean;
begin
  ResetFlags;
  try
    Move(Value, Bits, SizeOf(Bits));
    Exponent := Bits and ExponentMask;
    if (Probe = RTLPair) or ((Probe = Guarded) and
      ((Exponent = ExponentMask) or ((Exponent = 0) and (Bits and FractionMask <> 0)))) then
      Bad := IsNan(Value) or IsInfinite(Value)
    else
      Bad := Exponent = ExponentMask;
    Result.Flags := Flags;
    if Bad then Result.Outcome := 'nonfinite' else Result.Outcome := 'finite';
  except
    on E: EMathError do
    begin
      Result.Outcome := E.ClassName;
      Result.Flags := 0;
    end;
  end;
  ResetFlags;
end;

procedure Compare(const LabelText: string; Mask: TFPUExceptionMask);
var
  Exponent, Sign, Count, Different, GuardDiff, Traps, SubDiff, NaNDiff: Integer;
  Fraction, Bits: QWord;
  Value: Double;
  Ref, Raw, Safe: TObservation;
begin
  SetExceptionMask(Mask);
  Count := 0;
  Different := 0;
  GuardDiff := 0;
  Traps := 0;
  SubDiff := 0;
  NaNDiff := 0;
  for Sign := 0 to 1 do
    for Exponent := 0 to 2047 do
      for Fraction in Fractions do
      begin
        Bits := (QWord(Sign) shl 63) or (QWord(Exponent) shl 52) or Fraction;
        Move(Bits, Value, SizeOf(Value));
        Ref := Observe(Value, RTLPair);
        Raw := Observe(Value, ExponentBits);
        Safe := Observe(Value, Guarded);
        if (GetExceptionMask <> Mask) or (Raw.Flags <> 0) or
          ((Raw.Outcome = 'nonfinite') <> (Exponent = 2047)) or
          ((Raw.Outcome = 'finite') <> (Exponent <> 2047)) then
          raise Exception.Create('bit classification or exception mask changed');
        if Ref.Outcome[1] = 'E' then Inc(Traps);
        if (Raw.Outcome <> Ref.Outcome) or (Raw.Flags <> Ref.Flags) then
        begin
          Inc(Different);
          if Exponent = 0 then Inc(SubDiff);
          if (Exponent = 2047) and (Fraction <> 0) then Inc(NaNDiff);
        end;
        if (Safe.Outcome <> Ref.Outcome) or (Safe.Flags <> Ref.Flags) then Inc(GuardDiff);
        Inc(Count);
      end;
  WriteLn(LabelText, ' cases=', Count, ' traps=', Traps, ' raw_diff=', Different,
    ' exp0_diff=', SubDiff, ' nan_diff=', NaNDiff, ' guarded_diff=', GuardDiff);
  if (Count <> 20480) or (GuardDiff <> 0) then raise Exception.Create('guard mismatch');
end;

procedure CheckFlags(const X: Double);
var
  Y: Double;
begin
  ResetFlags;
  Y := X / X;
  if (Flags and $0101 = 0) or not IsNan(Y) then
    raise Exception.Create('invalid operation control missing');
  ResetFlags;
  if Flags <> 0 then raise Exception.Create('sticky flags not cleared');
end;

var
  Saved, Masked: TFPUExceptionMask;
begin
  Saved := GetExceptionMask;
  Masked := [exInvalidOp, exDenormalized, exZeroDivide, exOverflow, exUnderflow, exPrecision];
  try
    Compare('default', Saved);
    SetExceptionMask(Masked);
    CheckFlags(0);
    Compare('masked', Masked);
    Compare('trap-invalid', Masked - [exInvalidOp]);
    Compare('trap-denormal', Masked - [exDenormalized]);
  finally
    ResetFlags;
    SetExceptionMask(Saved);
  end;
end.
