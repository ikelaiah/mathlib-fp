# 2.19.0 numerical evidence

The [numerical catalogue](numerical-evidence.json) retains the 2.18.0
families and budgets. The new kernel implements existing Double
multiplication. It introduces no new scalar kind or error allowance.

The portable `MultiplyInto` computes each element in increasing inner-index
order with magnitude-dependent compensation. The SSE2 routine broadcasts
one left element into two lanes, multiplies by adjacent right elements and
selects the correction operands independently. It uses no fused operations
or horizontal reductions. For finite outputs the [tests](../../../tests/TestParallelMultiply.pas)
compare every bit, including the sign of zero, under the same rounding mode.

The [integrated benchmark](../../../benchmarks/SimdDoubleIntegrated.lpr)
uses deterministic sine and cosine inputs. The tests add cancellation,
mixed scales, unaligned views, empty reductions, odd tails, aliasing,
strided storage, four rounding modes and worker exceptions. The
[seven SIMD mutations](../../../tools/check_simd_mutations.py) use isolated
source copies and one named FPCUnit test. Enabled and forced-fallback
controls must pass. A detected fault must produce one assertion failure
with zero test errors. The [retained spectral evidence](../2.18.0/numerical-evidence-provenance.md)
and standard catalogue mutation tests run independently.
