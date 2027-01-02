program RepeatedSolves;

{$mode objfpc}{$H+}{$J-}

uses
  SysUtils, AlgebraLib.DenseMatrices, AlgebraLib.DenseSolvers,
  AlgebraLib.DenseDecompositions;

var
  Stiffness, Loads, First, Next: IDenseDoubleMatrix;
  Factor: IDenseDoubleCholesky;
  Info: TDenseSolveDiagnostics;
begin
  { Two coupled springs. The stiffness stays fixed as the loads change. }
  Stiffness := TDenseDoubleMatrix.FromValues(2, 2, [4.0, 1.0, 1.0, 3.0]);
  Factor := FactorCholesky(Stiffness);

  { One column per load case. Solve the first two together. }
  Loads := TDenseDoubleMatrix.FromValues(2, 2, [6.0, 2.0, 7.0, -5.0]);
  First := Factor.Solve(Loads);

  { A later measurement uses the same factor and returns a fresh result. }
  Loads := TDenseDoubleMatrix.FromValues(2, 1, [9.0, 5.0]);
  Next := Factor.SolveWithInfo(Loads, Info);
  if not ((Info.BackwardError < 1E-14) and
          (Abs(First[0, 0] - 1) < 1E-13) and (Abs(First[1, 0] - 2) < 1E-13) and
          (Abs(First[0, 1] - 1) < 1E-13) and (Abs(First[1, 1] + 2) < 1E-13) and
          (Abs(Next[0, 0] - 2) < 1E-13) and (Abs(Next[1, 0] - 1) < 1E-13)) then
    raise Exception.Create('Unexpected displacement or backward error');
  WriteLn('First two loads, second displacement = ',
    Round(First[1, 0]), ', ', Round(First[1, 1]));
  WriteLn('Later displacement = ', Round(Next[0, 0]), ', ', Round(Next[1, 0]));
  WriteLn('Repeated solves: success');
end.
