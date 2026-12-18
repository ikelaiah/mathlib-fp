unit TruncatedPCAPrototype;

{ Benchmark only. Exercise the existing Jacobi SVD on a thin projection. }
{$mode objfpc}{$H+}{$J-}

interface

uses
  SysUtils, Math, MathBase.SharedTypes, MathBase.Random,
  AlgebraLib.DenseMatrices, AlgebraLib.DenseKernels,
  AlgebraLib.DenseDecompositions, MLLib.Analysis;

type
  EFitFailure = class(Exception);
  TDiagnostics = record
    Steps: SizeInt;
    Residual, Reconstruction: Double;
  end;

function PartialFit(const Data: IDenseDoubleMatrix; K, Budget: SizeInt;
  out Info: TDiagnostics): TPCAResult;
function Project(const Model: TPCAResult; const Rows: IDenseDoubleMatrix):
  IDenseDoubleMatrix;

implementation

function Project(const Model: TPCAResult; const Rows: IDenseDoubleMatrix):
  IDenseDoubleMatrix;
var
  I, J, C: SizeInt;
  Dot: Double;
begin
  if Rows.Cols <> Length(Model.Mean) then
    raise EFitFailure.Create('shape');
  Result := TDenseDoubleMatrix.Zeros(Rows.Rows, Model.Components.Rows);
  for I := 0 to Rows.Rows - 1 do
    for C := 0 to Model.Components.Rows - 1 do
    begin
      Dot := 0;
      for J := 0 to Rows.Cols - 1 do
        Dot := Dot + (Rows[I, J] - Model.Mean[J]) * Model.Components[C, J];
      Result[I, C] := Dot;
    end;
end;

{ Compact surviving columns in place. The cutoff is relative to the
  block norm and is only a screening rule for the measured inputs. }
function Orthonormalize(const Block: IDenseDoubleMatrix; K: SizeInt):
  IDenseDoubleMatrix;
var
  I, J, C, Pass, Count: SizeInt;
  Dot, Scale, Norm: Double;
begin
  Scale := 0;
  for I := 0 to Block.Rows - 1 do
    for J := 0 to Block.Cols - 1 do
      Scale := Scale + Sqr(Block[I, J]);
  Scale := Sqrt(Scale) * 1e-12;
  Count := 0;
  for J := 0 to Block.Cols - 1 do
  begin
    for Pass := 1 to 2 do
      for C := 0 to Count - 1 do
      begin
        Dot := 0;
        for I := 0 to Block.Rows - 1 do
          Dot := Dot + Block[I, C] * Block[I, J];
        for I := 0 to Block.Rows - 1 do
          Block[I, J] := Block[I, J] - Dot * Block[I, C];
      end;
    Norm := 0;
    for I := 0 to Block.Rows - 1 do
      Norm := Norm + Sqr(Block[I, J]);
    Norm := Sqrt(Norm);
    if Norm <= Scale then Continue;
    for I := 0 to Block.Rows - 1 do
      Block[I, Count] := Block[I, J] / Norm;
    Inc(Count);
  end;
  if Count < K then raise EFitFailure.Create('rank');
  Result := Block.View(0, 0, Block.Rows, Count);
end;

{ Avoid materializing a second full-size matrix for the transpose. }
function TransposedProduct(const A, P: IDenseDoubleMatrix): IDenseDoubleMatrix;
var
  I, J, C: SizeInt;
  Dot: Double;
begin
  Result := TDenseDoubleMatrix.Zeros(A.Cols, P.Cols);
  for J := 0 to A.Cols - 1 do
    for C := 0 to P.Cols - 1 do
    begin
      Dot := 0;
      for I := 0 to A.Rows - 1 do
        Dot := Dot + A[I, J] * P[I, C];
      Result[J, C] := Dot;
    end;
end;

function ReconstructionError(const A: IDenseDoubleMatrix;
  const Model: TPCAResult; Energy: Double): Double;
var
  I, J, C: SizeInt;
  Error, Sum: Double;
begin
  Sum := 0;
  for I := 0 to A.Rows - 1 do
    for J := 0 to A.Cols - 1 do
    begin
      Error := A[I, J];
      for C := 0 to Model.Components.Rows - 1 do
        Error := Error - Model.Scores[I, C] * Model.Components[C, J];
      Sum := Sum + Sqr(Error);
    end;
  Result := Sqrt(Sum / Energy);
end;

function PartialFit(const Data: IDenseDoubleMatrix; K, Budget: SizeInt;
  out Info: TDiagnostics): TPCAResult;
var
  A, Q, P, Left, Scores: IDenseDoubleMatrix;
  Factor: IDenseDoubleSVD;
  S: TDoubleArray;
  Generator: TLocalRandom;
  I, J, C, B, Step: SizeInt;
  Energy, D, Error: Double;
begin
  Result := Default(TPCAResult);
  Info := Default(TDiagnostics);
  if (K < 1) or (K >= Min(Data.Rows - 1, Data.Cols)) then
    raise EFitFailure.Create('invalid_k');
  if (Budget < 1) or (Budget > 32) then
    raise EFitFailure.Create('invalid_budget');
  B := Min(K + 4, Min(Data.Rows - 1, Data.Cols));
  SetLength(Result.Mean, Data.Cols);
  A := TDenseDoubleMatrix.Zeros(Data.Rows, Data.Cols);
  Energy := 0;
  for J := 0 to Data.Cols - 1 do
  begin
    for I := 0 to Data.Rows - 1 do
    begin
      D := Data[I, J];
      if IsNan(D) or IsInfinite(D) then raise EFitFailure.Create('nonfinite');
      Result.Mean[J] := Result.Mean[J] + D;
    end;
    Result.Mean[J] := Result.Mean[J] / Data.Rows;
    for I := 0 to Data.Rows - 1 do
    begin
      D := Data[I, J] - Result.Mean[J];
      A[I, J] := D;
      Energy := Energy + Sqr(D);
    end;
  end;
  if Energy = 0 then raise EFitFailure.Create('zero');

  Generator := TLocalRandom.Seeded(220);
  Q := TDenseDoubleMatrix.Zeros(Data.Cols, B);
  for J := 0 to Q.Cols - 1 do
    for I := 0 to Q.Rows - 1 do
      Q[I, J] := Generator.NextDouble - 0.5;
  Q := Orthonormalize(Q, K);
  for Step := 1 to Budget do
  begin
    P := Orthonormalize(Multiply(A, Q), K);
    Factor := FactorSVD(TransposedProduct(A, P));
    if Factor.NumericalRank < K then raise EFitFailure.Create('rank');
    Q := Factor.U;
    S := Factor.SingularValues;
    Scores := Multiply(A, Q.View(0, 0, Q.Rows, K));
    Left := Multiply(P, Factor.V.View(0, 0, P.Cols, K));
    Info.Steps := Step;
    Info.Residual := 0;
    for C := 0 to K - 1 do
    begin
      Error := 0;
      for I := 0 to A.Rows - 1 do
        Error := Error + Sqr(Scores[I, C] - S[C] * Left[I, C]);
      Info.Residual := Max(Info.Residual, Sqrt(Error) / S[C]);
    end;
    if Info.Residual <= 1e-9 then
    begin
      Result.Components := Transpose(Q.View(0, 0, Q.Rows, K));
      Result.Scores := Scores;
      SetLength(Result.SingularValues, K);
      SetLength(Result.ExplainedVariance, K);
      SetLength(Result.ExplainedRatio, K);
      for C := 0 to K - 1 do
      begin
        Result.SingularValues[C] := S[C];
        Result.ExplainedVariance[C] := Sqr(S[C]) / (Data.Rows - 1);
        Result.ExplainedRatio[C] := Sqr(S[C]) / Energy;
      end;
      Info.Reconstruction := ReconstructionError(A, Result, Energy);
      Exit;
    end;
  end;
  raise EFitFailure.Create('exhausted');
end;

end.
