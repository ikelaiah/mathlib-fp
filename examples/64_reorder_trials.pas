program ReorderTrials;

{$mode objfpc}{$H+}

uses
  SysUtils, AlgebraLib.NDArrays, AlgebraLib.DenseMatrices;

var
  Raw, Bias, Gain, Calibrated, Trials, Centered: TDoubleNDArray;
  SecondTrial: IDenseDoubleMatrix;
begin
  { Example 62 readings supplied in channel, sample, trial order. }
  Raw := TDoubleNDArray.FromValues([3,2,2],
    [11,17,14,20, 22,28,25,31, 33,39,36,42]);
  Bias := TDoubleNDArray.FromValues([3,1,1], [10,20,30]);
  Gain := TDoubleNDArray.FromValues([3,1,1], [2,1,0.5]);
  Calibrated := Raw.Subtract(Bias).MultiplyElements(Gain);

  { Output axis 0 takes input axis 2, giving trial, sample, channel. }
  Trials := Calibrated.PermuteAxes([2,1,0]);
  SecondTrial := Trials.Slice(0,1,1).Reshape([2,3]).ToMatrix;
  Centered := Trials.Subtract(Trials.Mean(1, True));
  if (SecondTrial[0,0] <> 14) or (SecondTrial[1,0] <> 20) or
     (Trials.Mean(1).ValueAt([1,0]) <> 17) or
     (Centered.ValueAt([1,0,0]) <> -3) then
    raise Exception.Create('Unexpected trial layout');

  WriteLn('Trial 1, channel 0 samples = ', SecondTrial[0,0]:0:1, ', ', SecondTrial[1,0]:0:1);
  WriteLn('Reordered mean = ', Trials.Mean(1).ValueAt([1,0]):0:2);
  WriteLn('Reshape alone = ', Calibrated.Reshape([2,2,3]).Mean(1).ValueAt([1,0]):0:2);
  WriteLn('Centered first reading = ', Centered.ValueAt([1,0,0]):0:1);
  WriteLn('Axis permutation: success');
end.
