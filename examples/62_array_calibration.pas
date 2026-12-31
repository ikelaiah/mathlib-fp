program ArrayCalibration;

{$mode objfpc}{$H+}{$J-}

uses
  SysUtils, AlgebraLib.NDArrays, AlgebraLib.DenseMatrices;

var
  Raw, Bias, Gain, Calibrated: TDoubleNDArray;
  SecondTrial: IDenseDoubleMatrix;
begin
  { Two trials, two samples per trial, three channels per sample. }
  Raw := TDoubleNDArray.FromValues([2, 2, 3],
    [11,22,33, 14,25,36, 17,28,39, 20,31,42]);
  Bias := TDoubleNDArray.FromValues([3], [10,20,30]);
  Gain := TDoubleNDArray.FromValues([3], [2,1,0.5]);
  Calibrated := Raw.Subtract(Bias).MultiplyElements(Gain);

  { Select trial 1, then remove its singleton axis for a dense solver. }
  SecondTrial := Calibrated.Slice(0, 1, 1).Reshape([2, 3]).ToMatrix;
  if (Calibrated.ValueAt([0, 0, 2]) <> 1.5) or
     (SecondTrial[0, 0] <> 14) or (SecondTrial[1, 2] <> 6) then
    raise Exception.Create('Unexpected calibrated sample');
  WriteLn('Calibrated values = ', Calibrated.ElementCount);
  WriteLn('Trial 1, sample 0, channel 0 = ', SecondTrial[0, 0]:0:1);
  WriteLn('Trial 1, sample 1, channel 2 = ', SecondTrial[1, 2]:0:1);
  WriteLn('Array calibration: success');
end.
