program TestRunner;

{$mode objfpc}{$H+}{$J-}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Classes
  , consoletestrunner
  , TestMathBase
  , TestExactArithmetic
  , TestSpecialFunctions
  , TestModifiedBessel
  , TestEllipticIntegrals
  , TestExponentialIntegrals
  , TestGaussHypergeometric
  , TestJacobiElliptic
  , TestComplexLib
  , TestVectorTransforms
  , TestVectorViews
  , TestAlgebraLib
  , TestDenseMatrices
  , TestNDArrays
  , TestArrayReductions
  , TestAxisPermutation
  , TestMultiAxis
  , TestDenseDecompositions
  , TestParallelMultiply
  , TestDoubleTeam
  , TestSparseMatrices
  , TestIterativeSolvers
  , TestStructuredSolvers
  , TestSparseInterchange
  , TestPartialEigensystems
  , TestFinanceLib
  , TestFinanceAliases
  , TestStatsLib
  , TestGLM, TestGLMOffsets, TestGLMFrequency, TestPredictionPersistence
  , TestPLS
  , TestValidation
  , TestTruncatedPCA
  , TestEngineeringLib
  , TestEngineeringLib_FluidDynamics
  , TestEngineeringLib_Signal
  , TestEngineeringLib_Thermodynamics
  , TestEngineeringLib_UnitConversion
  , TestEngineeringLib_Aliases
  , TestNumericsLib
  , TestNumericalModelling
  , TestProbabilityLib
  , TestCombinatoricsLib
  , TestOptimizationLib
  , TestGlobalOptimization
  , TestTimeSeriesLib
  , TestMaskedKalman
  , TestKalmanSmoothing
  , TestMLLib
  , TestGeometryLib
  , TestAppliedNumerics
  , TestSOSIIR
  , TestPolyphaseResampling, TestDSPCheckpoints, TestFIRResponse
  , TestSpectralPlans
  , TestPublicAPI;

type

  { TMyTestRunner }

  TMyTestRunner = class(TTestRunner)
  protected
  // override the protected methods of TTestRunner to customize its behavior
  end;

var
  Application: TMyTestRunner;

begin
  Application := TMyTestRunner.Create(nil);
  Application.Initialize;
  Application.Title := 'mathlib-fp Test Runner';
  Application.Run;
  Application.Free;
end.
