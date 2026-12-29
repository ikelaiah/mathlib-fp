program PolyphaseResampling;

{ Convert 48 kHz measurements to 32 kHz. An unfiltered 20 kHz component
  would fold onto 12 kHz, so measure those two tones separately. }
{$mode objfpc}{$H+}{$J-}

uses
  SysUtils, Math, MathBase.SharedTypes, EngineeringLib.DSP;

const
  InputHz = 48000;
  OutputHz = 32000;
  Split = 2402;

function Tone(Hz: Integer): TDoubleArray;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, 4801);
  for I := 0 to High(Result) do Result[I] := Sin(2 * Pi * Hz * I / InputHz);
end;

function Amplitude(const Y: TDoubleArray; Hz: Integer): Double;
const
  Start = 64;
  Count = 3072;
var
  I: Integer;
  Angle, Re, Im: Double;
begin
  { Measure whole cycles away from startup and the final filter tail. }
  Re := 0;
  Im := 0;
  for I := Start to Start + Count - 1 do
  begin
    Angle := 2 * Pi * Hz * I / OutputHz;
    Re := Re + Y[I] * Cos(Angle);
    Im := Im + Y[I] * Sin(Angle);
  end;
  Result := 2 * Hypot(Re, Im) / Count;
end;

var
  Stream: TPolyphaseResampler;
  X, Y, First, Second, Tail, Combined: TDoubleArray;
  InBand, Folded: Double;
begin
  X := Tone(12000);
  Y := TDSPKit.ResamplePolyphase(X, 2, 3);
  InBand := Amplitude(Y, 12000);
  Folded := Amplitude(TDSPKit.ResamplePolyphase(Tone(20000), 2, 3), 12000);

  Stream := TPolyphaseResampler.Create(2, 3);
  WriteLn('48000 Hz to 32000 Hz');
  WriteLn('Delay = ', Stream.DelaySamples:0:1, ' output samples (',
    1000 * Stream.DelaySamples / OutputHz:0:3, ' ms)');
  WriteLn('Predicted output including tail = ', Stream.OutputCount(Length(X), True));
  First := Stream.ProcessBlock(Copy(X, 0, Split));
  Second := Stream.ProcessBlock(Copy(X, Split, Length(X) - Split));
  Tail := Stream.Flush;
  Combined := Concat(First, Second, Tail);
  WriteLn('Before flush = ', Length(First) + Length(Second),
    ', tail = ', Length(Tail), ', total = ', Length(Combined));
  WriteLn('12 kHz amplitude = ', InBand:0:8);
  WriteLn('20 kHz alias at 12 kHz = ', Folded:0:8);
  if (Length(Combined) <> Length(Y)) or
     not CompareMem(@Combined[0], @Y[0], Length(Y) * SizeOf(Double)) then
    raise Exception.Create('Streaming and batch samples differ.');
  if (Abs(InBand - 1) > 0.005) or (Folded > 0.002) then
    raise Exception.Create('Unexpected tone response.');
  WriteLn('polyphase resampling: success');
end.
