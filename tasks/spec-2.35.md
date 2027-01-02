# 2.35.0 repeated linear solves

The [roadmap](../docs/project/roadmap.md#release-candidate-target-2350--repeated-linear-solves)
asks what a caller gains by retaining a factor across new right-hand sides.
Version 2.34.0 already provides immutable LU and Cholesky factors with
fresh solve results. Measure that baseline before adding any interface.

## Protocol fixed before timing

- Use one thread and portable FPC 3.2.2 with `-O3` on Linux x86-64 and
  Win64. Compile the v2.34.0 solver under a different unit name in the
  same process. Measure the local VM separately.
- Use deterministic dense Double systems of orders 32 and 96, with
  one or eight columns per right-hand side. Include row pivoting for
  general systems and symmetric positive-definite systems for Cholesky.
  Measure factor creation, the first result including factorization,
  eight calls on a retained factor, a complete eight-call batch with
  one factor, and eight independent factorizations and solves.
  Alternate right-hand sides. Include validation and result allocation.
- Rotate the order of paired measurements for five samples per process,
  report medians and repeat in three processes. Use a monotonic clock.
  Measure allocation calls and peak additional heap separately without
  timing hooks. Also time rectangular matrix products with caller-owned
  destinations, including tall and wide operands. Do not charge input
  preparation or numerical checks to the solver.
- Check all entries against the old solver bit for bit and against known
  solutions. Independently compute the infinity-norm scaled residual
  `||B-AX||∞ / (||A||∞ ||X||∞ + ||B||∞)`. Require finite values, at
  most `1e-12` scaled residual and `1e-10` forward error on ordinary
  cases. Include increasingly ill-conditioned systems to demonstrate
  why small residuals alone do not imply accurate solutions.
- Prototype only the substitution loops on contiguous Double data.
  Keep pivoting, validation, scalar operation order and result ownership.
  Require at least 1.2× on retained solves and 1.05× on complete batches
  on a common case for each method in two of three processes on both
  hosted systems. Investigate repeatable regressions above 5%. Require
  no extra allocations or peak bytes for retained solves.
- Exercise the existing path on other scalar types and unavailable
  storage. Include empty and strided inputs, errors, independent results,
  diagnostics and runtime checks. No public signature or precision change
  is planned. Reconsider destination reuse only if the evidence warrants it.
