program HistoricalTrajectory;

{ A cart reports position once a second. Reconstruct its path after the
  receiver comes back online, keeping the original forecast for comparison. }
{$mode objfpc}{$H+}{$J-}

uses
  SysUtils, Math, MathBase.SharedTypes, AlgebraLib.DenseMatrices,
  TimeSeriesLib.StateSpace;

function Cart: TMultivariateKalmanFilter;
var
  Model: TMultivariateKalmanConfiguration;
begin
  { State = position (m), velocity (m/s). Only position is measured. }
  Model := TMultivariateKalmanConfiguration.Create(
    TDenseDoubleMatrix.FromValues(2, 2, [1, 1, 0, 1]),
    TDenseDoubleMatrix.FromValues(1, 2, [1, 0]),
    TDenseDoubleMatrix.FromValues(2, 2, [0.05, 0, 0, 0.02]),
    TDenseDoubleMatrix.FromValues(1, 1, [0.25]));
  Result := TMultivariateKalmanFilter.Create(Model, TDoubleArray.Create(0, 1),
    TDenseDoubleMatrix.FromValues(2, 2, [0.25, 0, 0, 0.25]));
end;

var
  Filter: TMultivariateKalmanFilter;
  Readings: IDenseDoubleMatrix;
  Missing, Present: TKalmanObservationMask;
  Masks: TKalmanObservationMasks;
  Forecast: TMultivariateKalmanForecast;
  Filtered: TMaskedKalmanSeriesResult;
  Smoothed: TKalmanSmoothingResult;
  I: Integer;
  FilteredSD, SmoothedSD: Double;
begin
  Filter := Cart;
  Smoothed := Filter.Smooth(TDenseDoubleMatrix.Zeros(0, 1));
  if Smoothed.StateMeans.Rows <> 0 then
    raise Exception.Create('Expected an empty interval');

  { The first reading arrives at one second. Nothing later is known yet. }
  Readings := TDenseDoubleMatrix.FromValues(1, 1, [1.2]);
  Smoothed := Filter.Smooth(Readings);
  Filter.Process(Readings);
  if Smoothed.StateMeans[0,0] <> Filter.StateMean[0] then
    raise Exception.Create('A single row must match the filtered state');

  { Save the three future observation means using only that first reading. }
  Forecast := Filter.Forecast(3);
  Readings := TDenseDoubleMatrix.FromValues(3, 1, [NaN, NaN, 5.5]);
  Missing := TKalmanObservationMask.Create(False);
  Present := TKalmanObservationMask.Create(True);
  Masks := TKalmanObservationMasks.Create(Missing, Missing, Present);

  { Both calls start at one second. Only ProcessMasked advances the filter. }
  WriteLn('Numeric history bytes = ', Filter.SmoothingHistoryBytes(Readings.Rows));
  Smoothed := Filter.SmoothMasked(Readings, Masks);
  Filtered := Filter.ProcessMasked(Readings, Masks);
  WriteLn('time (s) | forecast (m) | filtered (m) | smoothed (m) | filtered SD (m) | smoothed SD (m)');
  for I := 0 to Readings.Rows-1 do
  begin
    FilteredSD := Sqrt(Filtered.Steps[I].Values.StateCovariance[0,0]);
    SmoothedSD := Sqrt(Smoothed.StateCovariances[I][0,0]);
    WriteLn(I+2, ' | ', Forecast.ObservationMeans[I,0]:0:4,
      ' | ', Filtered.Steps[I].Values.StateMean[0]:0:4,
      ' | ', Smoothed.StateMeans[I,0]:0:4,
      ' | ', FilteredSD:0:4, ' | ', SmoothedSD:0:4);
    if not Masks[I][0] then
    begin
      if (Filtered.Steps[I].Values.StateMean[0] <> Forecast.ObservationMeans[I,0])
        or (SmoothedSD >= FilteredSD) then
        raise Exception.Create('Expected prediction through the gap and reduced uncertainty');
    end
    else if (Smoothed.StateMeans[I,0] <> Filtered.Steps[I].Values.StateMean[0])
      or (SmoothedSD <> FilteredSD) then
      raise Exception.Create('Final filtered and smoothed moments must agree');
  end;
  WriteLn('historical trajectory: success');
end.
