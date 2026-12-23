program SensorDropout;

{ Track position and velocity every half second. Channels report current
  position, velocity and an estimate of position half a second earlier. }
{$mode objfpc}{$H+}{$J-}

uses
  SysUtils, Math, MathBase.SharedTypes, AlgebraLib.DenseMatrices,
  TimeSeriesLib.StateSpace;

function Tracker: TMultivariateKalmanFilter;
var
  Model: TMultivariateKalmanConfiguration;
begin
  Model := TMultivariateKalmanConfiguration.Create(
    TDenseDoubleMatrix.FromValues(2, 2, [1, 0.5, 0, 1]),
    TDenseDoubleMatrix.FromValues(3, 2, [1, 0, 0, 1, 1, -0.5]),
    TDenseDoubleMatrix.FromValues(2, 2, [0.0625, 0.015625, 0.015625, 0.03125]),
    { Correlated sensor noise, including channels 0 and 2. }
    TDenseDoubleMatrix.FromValues(3, 3, [
      0.5,     0.0625,  -0.125,
      0.0625,  0.25,     0.03125,
     -0.125,   0.03125,  0.375]));
  Result := TMultivariateKalmanFilter.Create(Model, TDoubleArray.Create(2, 0.5),
    TDenseDoubleMatrix.FromValues(2, 2, [1, 0.25, 0.25, 0.5]));
end;

var
  Filter: TMultivariateKalmanFilter;
  Data: IDenseDoubleMatrix;
  All, None: TKalmanObservationMask;
  Masks: TKalmanObservationMasks;
  Batch: TMaskedKalmanSeriesResult;
  Step: TMaskedKalmanStep;
  I, J: Integer;
  Channels: string;
  Variance, Previous: Double;
begin
  { The receiver supplies validity flags separately. Only the flags decide
    which channels to use. NaN makes accidental reads easier to spot. }
  Data := TDenseDoubleMatrix.FromValues(6, 3, [
    2.5, 0.75, 2,
    3,   NaN,  2.125,
    NaN, 0.625, NaN,
    NaN, NaN,  NaN,
    NaN, NaN,  NaN,
    4.5, 1,    4]);
  All := TKalmanObservationMask.Create(True, True, True);
  None := TKalmanObservationMask.Create(False, False, False);
  Masks := TKalmanObservationMasks.Create(All,
    TKalmanObservationMask.Create(True, False, True),
    TKalmanObservationMask.Create(False, True, False), None, None, All);

  Filter := Tracker;
  Batch := Filter.ProcessMasked(Data, Masks);
  WriteLn('time (s) | channels | position (m) | position SD (m) | log likelihood');
  Previous := 0;
  for I := 0 to High(Batch.Steps) do
  begin
    Step := Batch.Steps[I];
    Channels := '';
    for J := 0 to High(Step.ObservedIndices) do
    begin
      if J > 0 then Channels := Channels + ',';
      Channels := Channels + IntToStr(Step.ObservedIndices[J]);
    end;
    Variance := Step.Values.StateCovariance[0,0];
    if Channels = '' then
    begin
      Channels := 'gap';
      if (Step.Values.LogLikelihood <> 0) or (Step.Values.InnovationCovariance <> nil)
        or not (Variance > Previous) then
        raise Exception.Create('Expected prediction only and growing uncertainty');
    end;
    if (I = High(Batch.Steps)) and not (Variance < Previous) then
      raise Exception.Create('Expected lower uncertainty after reacquisition');
    WriteLn(((I+1)*0.5):0:1, ' | ', Channels, ' | ', Step.Values.StateMean[0]:0:4,
      ' | ', Sqrt(Variance):0:4, ' | ', Step.Values.LogLikelihood:0:4);
    Previous := Variance;
  end;
  WriteLn('Total log likelihood = ', Batch.LogLikelihood:0:4);
  WriteLn('sensor dropout: success');
end.
