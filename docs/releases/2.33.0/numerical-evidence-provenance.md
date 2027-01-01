# Numerical evidence for 2.33.0

The [catalogue](numerical-evidence.json) retains the 2.32.0 families
and error budgets. The new kernel implements the existing compensated
Double product. For finite results with identical floating-point settings,
each output must match `MultiplyInto` bit for bit, including signed zero.

[Dispatch tests](../../../tests/TestParallelMultiply.pas) use opposite
magnitude comparisons in adjacent lanes, cancellation across a block
boundary and rounding modes. Inputs include a term of one between
10¹⁰⁰ and its negative. Widths one through 33 exercise the transition
between scalar, two-column and four-column execution.
[Fault injection](../../../tools/check_simd_mutations.py) removes
correction, reverses the magnitude test and changes dispatch, tails,
fallback or tiling. Results are internal parity checks. See the
[2.19 derivation](../2.19.0/numerical-evidence-provenance.md) for the
reference order and the [2.32 record](../2.32.0/numerical-evidence-provenance.md)
for view coverage.
