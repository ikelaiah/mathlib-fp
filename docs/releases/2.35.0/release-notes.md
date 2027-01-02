# mathlib-fp 2.35.0 release candidate

When the coefficients stay fixed, keep one LU or Cholesky factor and
solve each new set of right-hand sides with it. [Example 69](../../../examples/69_repeated_solves.pas)
solves two loads together and a third later using one Cholesky factor.

On Linux x86-64 and Win64, contiguous Double factors and results now
use direct indexing for forward and backward substitution. Existing
programs pick up the change on recompilation. No new flags or dependencies
are needed. Pivoting, diagnostics and ownership remain unchanged. Every
call still returns an independent matrix. Other targets, scalar types
and noncontiguous result storage use the existing indexed implementation.

In the [hosted study](../../../benchmarks/repeated-solves-2.35.md),
eight solves including one factorization ran 1.12× to 4.90× faster than
2.34.0. Once the factor was available, eight solves ran 5.12× to 14.69×
faster. These ranges cover the tested matrix sizes and hosts. For one
right-hand side, factorization can still dominate the total cost.

See the [guide](../../guides/domains/dense-linear-algebra.md#solve-repeated-systems),
[library comparison](../../guides/topics/comparison.md) and
[qualification](qualification.md).
