program TruncatedPCASensors;

{ Compress a batch of synthetic temperature readings. Fit two directions
  on the first cycle only, then reconstruct a separate, warmer cycle. }
{$mode objfpc}{$H+}{$J-}

uses
  SysUtils, Math, AlgebraLib.DenseMatrices, MLLib.Analysis;

const
  Sensors = 12;
  Retained = 2;

function Readings(Count: Integer; PhaseOffset, Warming: Double): IDenseDoubleMatrix;
var
  I, J: Integer;
  Phase, Side: Double;
begin
  Result := TDenseDoubleMatrix.Zeros(Count, Sensors);
  for I := 0 to Count - 1 do
  begin
    Phase := 2 * Pi * (I + PhaseOffset) / Count;
    for J := 0 to Sensors - 1 do
    begin
      if J < Sensors div 2 then Side := 1 else Side := -1;
      { Shared heating, a left/right gradient and smaller sensor-specific
        variations at different frequencies. Temperatures are in Celsius. }
      Result[I,J] := 20 + 0.2 * J + Warming + 3 * Cos(Phase)
        + Side * 1.5 * Sin(Phase) + 0.2 * Sin((J + 2) * Phase);
    end;
  end;
end;

procedure Evaluate(const Model: TTruncatedPCAModel; const Held: IDenseDoubleMatrix);
var
  Scores: IDenseDoubleMatrix;
  I, J, C: SizeInt;
  Estimate, Baseline, Error, Count: Double;
begin
  Scores := TAnalysisKit.TransformTruncatedPCA(Model, Held);
  Baseline := 0;
  Error := 0;
  for I := 0 to Held.Rows - 1 do
    for J := 0 to Held.Cols - 1 do
    begin
      { Invert the projection using the training mean for each sensor. }
      Estimate := Model.Mean[J];
      for C := 0 to Scores.Cols - 1 do
        Estimate := Estimate + Scores[I,C] * Model.Components[C,J];
      Baseline := Baseline + Sqr(Held[I,J] - Model.Mean[J]);
      Error := Error + Sqr(Held[I,J] - Estimate);
    end;
  Count := Held.Rows * Held.Cols;
  Baseline := Sqrt(Baseline / Count);
  Error := Sqrt(Error / Count);
  WriteLn('Held-out rows: ', Held.Rows, ', scores per row: ', Scores.Cols);
  WriteLn('Held-out RMSE, training means only: ', Baseline:0:4, ' C');
  WriteLn('Held-out RMSE, two components: ', Error:0:4, ' C');
  if (Scores.Cols <> Retained) or not (Error < 0.1 * Baseline) then
    raise Exception.Create('Held-out reconstruction check failed');
end;

var
  Training: IDenseDoubleMatrix;
  Fit: TTruncatedPCAResult;
  Fraction: Double;
begin
  Training := Readings(96, 0, 0);
  Fit := TAnalysisKit.FitTruncatedPCA(Training, Retained);
  Fraction := Fit.ExplainedRatio[0] + Fit.ExplainedRatio[1];
  WriteLn('Training rows: ', Training.Rows, ', sensors: ', Training.Cols);
  WriteLn('Training variance retained: ', (100 * Fraction):0:3, '%');
  WriteLn('Relative training reconstruction error: ', Fit.RelativeReconstructionError:0:6);
  if not ((Fraction > 0.99) and (Fraction < 1) and
    (Abs(Sqr(Fit.RelativeReconstructionError) + Fraction - 1) < 1e-10) and
    (Fit.RelativeResidual <= 1e-9)) then
    raise Exception.Create('Training diagnostics failed');

  { The new observations have different sample times and are 2 C warmer.
    Only the fitted model is needed for the next batch. }
  Evaluate(Fit.Model, Readings(32, 0.5, 2));
  WriteLn('truncated PCA: success');
end.
