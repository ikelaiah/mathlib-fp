program FIRResponse;

{ Choose an exact delay for a 48 kHz sensor and inspect two test tones. }
{$mode objfpc}{$H+}{$J-}

uses
  SysUtils, Math, MathBase.SharedTypes, MathBase.Complex,
  EngineeringLib.Signal, EngineeringLib.DSP;

const
  Rate = 48000;
  PassHz = 2400;
  StopHz = 9600;

var
  Design: TFIRLowPassDesign;
  Gain: TComplexArray;
  Input, Batch, Block, Tail: TDoubleArray;
  Filter: TStreamingFIR;
  I, Offset, Count: SizeInt;
  MaxError: Double;
begin
  { 4800 Hz is 20% of Nyquist, or 0.1 cycles per sample. }
  Design := TDSPKit.DesignFIRLowPassHz(65, Rate, 4800, wtHamming);
  Gain := TDSPKit.EvaluateFIRResponse(Design.Coefficients, Rate,
    TDoubleArray.Create(PassHz, StopHz));
  WriteLn('Taps = ', Length(Design.Coefficients), ', delay = ',
    Design.DelaySamples, ' samples');
  WriteLn('Gain at ', PassHz, ' Hz = ', Gain[0].Magnitude:0:8);
  WriteLn('Gain at ', StopHz, ' Hz = ', Gain[1].Magnitude:0:8);
  if (Abs(Gain[0].Magnitude - 1) > 0.005) or (Gain[1].Magnitude > 0.001) then
    raise Exception.Create('Test tone requirements failed');

  SetLength(Input, 481);
  for I := 0 to High(Input) do
    Input[I] := Sin(2 * Pi * PassHz * I / Rate) + Sin(2 * Pi * StopHz * I / Rate);
  Batch := TSignalKit.ApplyFIRFilter(Input, Design.Coefficients);
  Filter := TStreamingFIR.Create(Design.Coefficients);
  Offset := 0;
  MaxError := 0;
  while Offset < Length(Input) do
  begin
    Count := Min(37, Length(Input) - Offset);
    Block := Filter.ProcessBlock(Copy(Input, Offset, Count));
    for I := 0 to High(Block) do
      MaxError := Max(MaxError, Abs(Block[I] - Batch[Offset + I]));
    Inc(Offset, Count);
  end;
  { A finite recording needs M-1 zeros once, after the last real block. }
  SetLength(Tail, Length(Design.Coefficients) - 1);
  Block := Filter.ProcessBlock(Tail);
  for I := 0 to High(Block) do
    MaxError := Max(MaxError, Abs(Block[I] - Batch[Offset + I]));
  if (Offset + Length(Block) <> Length(Batch)) or (MaxError > 1E-12) then
    raise Exception.Create('Streaming and batch results differ');
  WriteLn('Outputs including tail = ', Length(Batch));
  WriteLn('FIR response: success');
end.
