program FIRResponseProbe;

{$mode objfpc}{$H+}{$J-}

uses
  SysUtils, MathBase.SharedTypes, MathBase.Complex,
  EngineeringLib.DSP, EngineeringLib.Signal;

var
  D: TFIRLowPassDesign;
  F: TDoubleArray;
  H: TComplexArray;
  I: Integer;
  Rate: Double;
begin
  DefaultFormatSettings.DecimalSeparator := '.';
  Rate := StrToFloat(ParamStr(2));
  D := TDSPKit.DesignFIRLowPassHz(StrToInt(ParamStr(1)), Rate,
    StrToFloat(ParamStr(3)), TWindowType(StrToInt(ParamStr(4))));
  WriteLn(D.DelaySamples);
  for I := 0 to High(D.Coefficients) do WriteLn(D.Coefficients[I]);
  SetLength(F, ParamCount - 4);
  for I := 0 to High(F) do F[I] := StrToFloat(ParamStr(I + 5));
  H := TDSPKit.EvaluateFIRResponse(D.Coefficients, Rate, F);
  for I := 0 to High(H) do WriteLn(H[I].Re, ' ', H[I].Im);
end.
