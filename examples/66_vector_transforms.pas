program VectorTransforms;

{$mode objfpc}{$H+}

uses
  SysUtils, AlgebraLib.Vectors;

var
  Raw, Offset, Watts, LogPower, Volts, Restored: TRealVector;
  I: Integer;
begin
  { One reading from each of three sensors with a shared gain. }
  Raw := TRealVector.Create(1, 3, 7);
  Offset := TRealVector.Create(-0.5, -0.5, -1.5);
  SetLength(Watts, Length(Raw));
  SetLength(LogPower, Length(Raw));
  TVectorKit.AxpyInto(1.5, Raw, Offset, Watts);

  { Natural logs relative to 1 W. For a 1 ohm load, Vrms = sqrt(P). }
  TVectorKit.LnInto(Watts, LogPower);
  Volts := TVectorKit.Sqrt(Watts);
  Restored := TVectorKit.Exp(LogPower);
  for I := 0 to High(Watts) do
    if Abs(Restored[I] - Watts[I]) > 1e-12 then
      raise Exception.Create('Power round trip failed');

  WriteLn('Channel 2 power = ', Watts[2]:0:1, ' W');
  WriteLn('Channel 2 RMS voltage = ', Volts[2]:0:1, ' V');
  WriteLn('Channel 2 log power = ', LogPower[2]:0:6);

  { Reject the entire next report if a sensor reads zero. The caller
    decides how to report missing data. No positive floor is invented. }
  Raw[2] := 1;
  TVectorKit.AxpyInto(1.5, Raw, Offset, Watts);
  try
    TVectorKit.LnInto(Watts, LogPower);
    raise Exception.Create('Expected a zero-power error');
  except
    on EVectorError do
    begin
      if Abs(LogPower[2] - System.Ln(9.0)) > 1e-12 then
        raise Exception.Create('Previous report changed');
      WriteLn('Zero power rejected, previous report retained');
    end;
  end;
  WriteLn('Vector transforms: success');
end.
