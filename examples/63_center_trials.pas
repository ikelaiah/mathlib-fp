program CenterTrials;

{$mode objfpc}{$H+}{$J-}

uses
  SysUtils, AlgebraLib.NDArrays;

var
  Readings, Means, Centered, Spread: TDoubleNDArray;
  PeakSample: TIndexNDArray;
  Trial, Channel: SizeInt;
begin
  { Calibrated data from Example 62, ordered by trial, sample and channel. }
  Readings := TDoubleNDArray.FromValues([2, 2, 3],
    [2,2,1.5, 8,5,3, 14,8,4.5, 20,11,6]);

  { Keep the sample axis so each mean stays aligned with its own trial. }
  Means := Readings.Mean(1, True);
  Centered := Readings.Subtract(Means);
  Spread := Centered.PopulationStandardDeviation(1);
  PeakSample := Readings.ArgMax(1);

  for Trial := 0 to 1 do
    for Channel := 0 to 2 do
      if Centered.ValueAt([Trial,0,Channel]) + Centered.ValueAt([Trial,1,Channel]) <> 0 then
        raise Exception.Create('The centered readings must sum to zero');
  if (Means.ValueAt([1,0,0]) <> 17) or (Centered.ValueAt([1,0,0]) <> -3) or
     (Spread.ValueAt([1,0]) <> 3) or (PeakSample.ValueAt([1,0]) <> 1) then
    raise Exception.Create('Unexpected trial statistics');

  WriteLn('Trial 1, channel 0 mean = ', Means.ValueAt([1,0,0]):0:1);
  WriteLn('Centered first reading = ', Centered.ValueAt([1,0,0]):0:1);
  WriteLn('Population standard deviation = ', Spread.ValueAt([1,0]):0:1);
  WriteLn('Peak sample index = ', PeakSample.ValueAt([1,0]));
  WriteLn('Trial centering: success');
end.
