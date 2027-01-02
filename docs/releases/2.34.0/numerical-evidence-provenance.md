# Numerical evidence for 2.34.0

The [catalogue](numerical-evidence.json) carries forward the existing
families and budgets. The new scheduler calls the same compensated
Double row kernel. No tolerance is introduced. The [team tests](../../../tests/TestDoubleTeam.pas)
compare bits with the serial blocked product under four rounding modes,
changing active counts, offset views, custom blocks and aliasing.
The [batch runner](../../../benchmarks/WorkerBatches.lpr) separately
compares every measured product with `MultiplyInto`. The
[workflow](workflow-qualification.md) provides an exact diagonal case.
