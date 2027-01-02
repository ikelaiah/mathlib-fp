# Numerical evidence for 2.35.0

The [catalogue](numerical-evidence.json) keeps the existing error budgets.
The [paired study](../../../benchmarks/RepeatedSolves.lpr) compares LU
and Cholesky outputs bit for bit with the released 2.34.0 solver. It
independently recomputes scaled residuals and checks known solutions.
Nearly dependent equations show why a residual rounded to zero can
coexist with appreciable forward error.

[Regression tests](../../../tests/TestDenseMatrices.pas) compare contiguous
and padded substitution under four rounding modes. The
[evidence checks](../../../tools/test_repeated_solves.py) validate complete
measurements, numerical limits, memory use and the decision rule.
Parallel multiplication still uses the compensated row kernel and the
[2.34.0 parity checks](../2.34.0/numerical-evidence-provenance.md).
