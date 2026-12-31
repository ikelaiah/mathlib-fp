program ChannelStatistics;

{$mode objfpc}{$H+}

uses
  SysUtils, AlgebraLib.NDArrays;

var
  A, Means, Centered, WithinTrials, Population, Sample: TDoubleNDArray;
begin
  { Calibrated readings from Example 64 in trial, channel, sample order. }
  A := TDoubleNDArray.FromValues([2,3,2],
    [2,8, 2,5, 1.5,3, 14,20, 8,11, 4.5,6]);
  Means := A.Mean([0,2], True);
  Centered := A.Subtract(Means);
  WithinTrials := A.PopulationVariance(2).Mean(0);
  Population := A.PopulationVariance([0,2]);
  Sample := A.SampleVariance([0,2]);

  if (Means.ValueAt([0,0,0]) <> 11) or (WithinTrials.ValueAt([0]) <> 9) or
     (Population.ValueAt([0]) <> 45) or (Sample.ValueAt([0]) <> 60) or
     (Centered.ValueAt([1,0,0]) <> 3) then
    raise Exception.Create('Unexpected channel statistics');

  WriteLn('Channel 0 mean = ', Means.ValueAt([0,0,0]):0:1);
  WriteLn('Mean within-trial variance = ', WithinTrials.ValueAt([0]):0:1);
  WriteLn('Overall population variance = ', Population.ValueAt([0]):0:1);
  WriteLn('Overall sample variance = ', Sample.ValueAt([0]):0:1);
  WriteLn('Centered trial starts = ', Centered.ValueAt([0,0,0]):0:1,
    ', ', Centered.ValueAt([1,0,0]):0:1);
  WriteLn('Channel statistics: success');
end.
