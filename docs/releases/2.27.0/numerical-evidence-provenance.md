# Numerical evidence for 2.27.0

The [catalogue](numerical-evidence.json) retains every 2.26.0 budget
and adds single-axis array reductions. Run
`python3 benchmarks/run_array_reduction_feasibility.py --library`
with FPC 3.2.2 and NumPy 2.3.5. The [Pascal probe](../../../benchmarks/ArrayReductionProbe.lpr)
calls the public methods in checked and optimized builds.

The [independent driver](../../../benchmarks/run_array_reduction_feasibility.py)
uses NumPy for 2,584 cases and rational sums and central moments for
seven stress cases. The latter use the exact binary64 inputs, round each
variance to binary64 and take its square root for the deviation.
Verify result shapes, first indices, extrema and fixture sums exactly.
Other results must agree to 1e−12 times the larger of one and the
absolute reference. Stress fixtures also require relative agreement
to 1e−12, including exact agreement with zero.

The [measurements](../../../benchmarks/array-reductions-2.27.md#phase-3-engineering-evidence)
cover 66,848 values and four rejections per build on Linux x86-64,
Win64 and Win32. The independent comparison requires NumPy. Archive
checks use the [Pascal tests](../../../tests/TestArrayReductions.pas)
and [fault driver](../../../tools/check_array_reduction_mutations.py).
Two catalogue faults remove compensation and change the sample divisor.
Both also appear in the 12 targeted checks.
