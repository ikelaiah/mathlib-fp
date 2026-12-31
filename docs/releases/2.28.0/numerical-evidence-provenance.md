# Numerical evidence for 2.28.0

The [catalogue](numerical-evidence.json) retains all [2.27.0 budgets](../2.27.0/numerical-evidence-provenance.md)
and adds an exact check for `axis_permutation`. Run
`python3 benchmarks/check_axis_permutation.py` with FPC 3.2.2 and NumPy 2.3.5.

The [driver](../../../benchmarks/check_axis_permutation.py) builds a dictionary
keyed by input coordinates. It looks up each output word using the inverse
axis order and cross-checks the resulting shape and sequence with NumPy
`transpose` on unsigned integers. The [Pascal probe](../../../benchmarks/AxisPermutationProbe.lpr)
uses the public operation in checked and optimized builds. All 34,819
words per build must match exactly, including signed zeros, subnormals,
infinities and NaN payloads. Eleven malformed orders must fail.

The [unit tests](../../../tests/TestAxisPermutation.pas) also cover invalid
records, detachment, large empty shapes and the matrix handoff. The
catalogue changes a mapped stride and the shape returned for empty data.
The [targeted gate](../../../tools/check_axis_permutation_mutations.py)
includes these two faults among eight. Their counts overlap.
See the [measurements](../../../benchmarks/axis-permutation-2.28.md).
