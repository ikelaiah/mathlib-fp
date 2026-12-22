unit TestTruncatedPCA;

{$mode objfpc}{$H+}{$J-}

interface

uses
  SysUtils, Math, fpcunit, testregistry, AlgebraLib.DenseMatrices,
  MLLib.Analysis;

type
  TTestTruncatedPCA = class(TTestCase)
  private
    procedure RejectFit(const A: IDenseDoubleMatrix; K, Budget: SizeInt;
      Expected: ExceptClass);
    procedure RejectTransform(const Model: TTruncatedPCAModel;
      const A: IDenseDoubleMatrix);
  published
    procedure TestAnalyticSpectrumAndProjection;
    procedure TestTrainingOwnershipAndViews;
    procedure TestReplayAndSeed;
    procedure TestRankAndScale;
    procedure TestRepeatedSpaceAndConstantColumn;
    procedure TestIndependentStartAndBudget;
    procedure TestInvalidFit;
    procedure TestInvalidTransform;
  end;

implementation

uses
  MathBase.Random, AlgebraLib.DenseDecompositions;

{$I TruncatedPCAFixtures.inc}

procedure TTestTruncatedPCA.RejectFit(const A: IDenseDoubleMatrix;
  K, Budget: SizeInt; Expected: ExceptClass);
begin
  try
    TAnalysisKit.FitTruncatedPCA(A, K, Budget);
    Fail('Invalid or unconverged fit accepted');
  except
    on E: EAnalysisError do AssertTrue(E.Message, E.InheritsFrom(Expected));
  end;
end;

procedure TTestTruncatedPCA.RejectTransform(const Model: TTruncatedPCAModel;
  const A: IDenseDoubleMatrix);
begin
  try
    TAnalysisKit.TransformTruncatedPCA(Model, A);
    Fail('Invalid transform accepted');
  except
    on E: EAnalysisError do ;
  end;
end;

procedure TTestTruncatedPCA.TestAnalyticSpectrumAndProjection;
var
  A, Scores: IDenseDoubleMatrix;
  Fit: TTruncatedPCAResult;
  Full: TPCAResult;
  I, J, C: SizeInt;
  Direction, Dot: Double;
begin
  A := TDenseDoubleMatrix.FromValues(16, 8, Training);
  Full := TAnalysisKit.PCA(A, 2);
  Fit := TAnalysisKit.FitTruncatedPCA(A, 2);
  Scores := TAnalysisKit.TransformTruncatedPCA(Fit.Model,
    TDenseDoubleMatrix.FromValues(1, 8, Held));
  AssertTrue((Fit.Iterations > 1) and (Fit.Iterations <= 32));
  AssertTrue((Fit.RelativeResidual >= 0) and (Fit.RelativeResidual <= 1e-9));
  AssertEquals(Sqrt(1 - Ratio[0] - Ratio[1]), Fit.RelativeReconstructionError, 1e-10);
  for J := 0 to 7 do AssertEquals(Means[J], Fit.Model.Mean[J], 1e-12);
  for C := 0 to 1 do
  begin
    Direction := Sign(Fit.Model.Components[C, 0]);
    AssertEquals(Singular[C], Fit.SingularValues[C], 1e-9);
    AssertEquals(Full.SingularValues[C], Fit.SingularValues[C], 1e-9);
    AssertEquals(Variance[C], Fit.ExplainedVariance[C], 1e-8);
    AssertEquals(Ratio[C], Fit.ExplainedRatio[C], 1e-10);
    for J := 0 to 7 do
      AssertEquals(Basis[C*8+J], Direction * Fit.Model.Components[C,J], 1e-8);
    AssertEquals(Projection[C], Direction * Scores[0,C], 1e-7);
    for I := 0 to 15 do
    begin
      Dot := 0;
      for J := 0 to 7 do
        Dot := Dot + (A[I,J] - Means[J]) * Basis[C*8+J];
      AssertEquals(Dot, Direction * Fit.Scores[I,C], 1e-7);
    end;
  end;
end;

procedure TTestTruncatedPCA.TestTrainingOwnershipAndViews;
var
  A, B, Scores, Again: IDenseDoubleMatrix;
  Fit: TTruncatedPCAResult;
  Model: TTruncatedPCAModel;
  I, J: SizeInt;
begin
  A := TDenseDoubleMatrix.Zeros(16, 10).View(0, 1, 16, 8);
  for I := 0 to 15 do
    for J := 0 to 7 do A[I,J] := Training[I*8+J];
  Fit := TAnalysisKit.FitTruncatedPCA(A, 2);
  Model := Fit.Model;
  Scores := TAnalysisKit.TransformTruncatedPCA(Model, A);
  for I := 0 to 15 do
    for J := 0 to 1 do AssertEquals(Fit.Scores[I,J], Scores[I,J], 1e-10);
  Fit := Default(TTruncatedPCAResult);
  B := A.View(0, 0, 1, 8).Clone;
  A[0,0] := 1e6;
  Again := TAnalysisKit.TransformTruncatedPCA(Model, B);
  AssertEquals(Scores[0,0], Again[0,0], 1e-12);
  Again[0,0] := 42;
  Again := TAnalysisKit.TransformTruncatedPCA(Model, B);
  AssertEquals(Scores[0,0], Again[0,0], 1e-12);
end;

procedure TTestTruncatedPCA.TestReplayAndSeed;
var
  A: IDenseDoubleMatrix;
  First, Second: TTruncatedPCAResult;
  Saved: LongWord;
begin
  A := TDenseDoubleMatrix.FromValues(16, 8, Training);
  Saved := RandSeed;
  try
    RandSeed := 1234;
    First := TAnalysisKit.FitTruncatedPCA(A, 2);
    AssertEquals(1234, RandSeed);
    RandSeed := 1235;
    Second := TAnalysisKit.FitTruncatedPCA(A, 2);
    AssertEquals(1235, RandSeed);
    AssertEquals(First.Iterations, Second.Iterations);
    AssertTrue(CompareMem(First.Model.Components.DataPointer,
      Second.Model.Components.DataPointer, 16 * SizeOf(Double)));
  finally
    RandSeed := Saved;
  end;
end;

procedure TTestTruncatedPCA.TestRankAndScale;
var
  A: IDenseDoubleMatrix;
  Fit: TTruncatedPCAResult;
  X: Double;
  I: Integer;
begin
  A := TDenseDoubleMatrix.Zeros(6, 4);
  A[0,0] := 1;
  A[1,0] := -1;
  RejectFit(A, 2, 32, ETruncatedPCARankError);
  A[2,1] := 1e-13;
  A[3,1] := -1e-13;
  RejectFit(A, 2, 32, ETruncatedPCARankError);
  for I := 0 to 1 do
  begin
    if I = 0 then X := 1e140 else X := 1e-140;
    A[0,0] := X;
    A[1,0] := -X;
    A[2,1] := 0.5 * X;
    A[3,1] := -0.5 * X;
    Fit := TAnalysisKit.FitTruncatedPCA(A, 2);
    AssertEquals(0.8, Fit.ExplainedRatio[0], 1e-12);
    AssertEquals(Sqrt(2.0), Fit.SingularValues[0] / X, 1e-12);
    AssertEquals(0.4, Fit.ExplainedVariance[0] / X / X, 1e-12);
    AssertTrue(Fit.RelativeReconstructionError < 1e-12);
  end;
end;

procedure TTestTruncatedPCA.TestRepeatedSpaceAndConstantColumn;
var
  A: IDenseDoubleMatrix;
  Fit: TTruncatedPCAResult;
  I, J, C: Integer;
  Dot: Double;
begin
  A := TDenseDoubleMatrix.Zeros(8, 4);
  for I := 0 to 2 do
  begin
    A[2*I,I] := 1;
    A[2*I+1,I] := -1;
  end;
  for I := 0 to 7 do A[I,3] := 0.1;
  Fit := TAnalysisKit.FitTruncatedPCA(A, 2);
  for I := 0 to 1 do
  begin
    AssertEquals(1/3, Fit.ExplainedRatio[I], 1e-12);
    AssertEquals(0.0, Fit.Model.Components[I,3], 1e-12);
    for J := 0 to 1 do
    begin
      Dot := 0;
      for C := 0 to 3 do Dot := Dot + Fit.Model.Components[I,C] * Fit.Model.Components[J,C];
      AssertEquals(Ord(I=J), Dot, 1e-12);
    end;
  end;
end;

procedure TTestTruncatedPCA.TestIndependentStartAndBudget;
var
  A, Initial, Q: IDenseDoubleMatrix;
  Fit: TTruncatedPCAResult;
  Generator: TLocalRandom;
  W: array[0..5] of Double;
  I, J, C: Integer;
  Norm, Value: Double;
begin
  A := TDenseDoubleMatrix.Zeros(16, 8);
  for I := 0 to 7 do
  begin
    A[2*I,I] := 1;
    A[2*I+1,I] := -1;
  end;
  { Flat spectrum. Every initial block is invariant, but the discarded
    energy requires another start before reporting success. }
  RejectFit(A, 2, 1, ETruncatedPCAConvergenceError);
  Fit := TAnalysisKit.FitTruncatedPCA(A, 2, 2);
  AssertEquals(2, Fit.Iterations);
  AssertEquals(0.125, Fit.ExplainedRatio[0], 1e-12);
  A := TDenseDoubleMatrix.FromValues(16, 8, Training);
  RejectFit(A, 2, 1, ETruncatedPCAConvergenceError);

  { Give the first five-column start an invariant subspace that excludes
    the true leading vector. A residual-only solver would accept it. }
  Generator := TLocalRandom.Seeded(220);
  Initial := TDenseDoubleMatrix.Zeros(6, 5);
  for J := 0 to 4 do
    for I := 0 to 5 do Initial[I,J] := Generator.NextDouble - 0.5;
  Q := FactorSVD(Initial).U;
  Norm := 0;
  for I := 0 to 5 do
  begin
    W[I] := Ord(I = 0);
    for C := 0 to 4 do W[I] := W[I] - Q[I,C] * Q[0,C];
    Norm := Norm + Sqr(W[I]);
  end;
  AssertTrue(Norm > 1e-8);
  A := TDenseDoubleMatrix.Zeros(12, 6);
  for I := 0 to 5 do
    for J := 0 to 5 do
    begin
      Value := Ord(I = J) + 3 * W[I] * W[J] / Norm;
      A[I,J] := Value;
      A[I+6,J] := -Value;
    end;
  try
    TAnalysisKit.FitTruncatedPCA(A, 1);
    Fail('Missed leading direction accepted');
  except
    on E: ETruncatedPCAConvergenceError do
      AssertTrue(E.Message, Pos('disagree', E.Message) > 0);
  end;
end;

procedure TTestTruncatedPCA.TestInvalidFit;
var
  A: IDenseDoubleMatrix;
  I: Integer;
begin
  RejectFit(nil, 1, 32, EAnalysisError);
  RejectFit(TDenseDoubleMatrix.Zeros(2, 4), 1, 32, EAnalysisError);
  A := TDenseDoubleMatrix.FromValues(16, 8, Training);
  RejectFit(A, 0, 32, EAnalysisError);
  RejectFit(A, 8, 32, EAnalysisError);
  RejectFit(A, 1, 0, EAnalysisError);
  RejectFit(A, 1, 33, EAnalysisError);
  A[0,0] := NaN;
  RejectFit(A, 1, 32, EAnalysisError);
  A := TDenseDoubleMatrix.Zeros(6, 3);
  for I := 0 to 5 do A[I,0] := 0.1;
  RejectFit(A, 1, 32, EAnalysisError);
  A[0,0] := 1e200;
  RejectFit(A, 1, 32, EAnalysisError);
end;

procedure TTestTruncatedPCA.TestInvalidTransform;
var
  A: IDenseDoubleMatrix;
  Fit: TTruncatedPCAResult;
begin
  A := TDenseDoubleMatrix.FromValues(16, 8, Training);
  RejectTransform(Default(TTruncatedPCAModel), A);
  Fit := TAnalysisKit.FitTruncatedPCA(A, 2);
  RejectTransform(Fit.Model, nil);
  RejectTransform(Fit.Model, A.View(0, 0, 1, 7));
  A[0,0] := Infinity;
  RejectTransform(Fit.Model, A);
  A[0,0] := 1;
  Fit.Model.Mean[0] := NaN;
  RejectTransform(Fit.Model, A);
  Fit.Model.Mean[0] := 0;
  Fit.Model.Components[0,0] := Infinity;
  RejectTransform(Fit.Model, A);
end;

initialization
  RegisterTest(TTestTruncatedPCA);
end.
