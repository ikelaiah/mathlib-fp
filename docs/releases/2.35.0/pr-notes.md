# Review notes for 2.35.0

- Compare the [public declarations](../../reference/api/reference-2.35.0.md)
  with [2.34.0](../../reference/api/reference-2.34.0.md). They are unchanged.
- Inspect [substitution](../../../src/AlgebraLib.DenseSolvers.pas) after
  pivoting and validation. The [tests](../../../tests/TestDenseMatrices.pas)
  exercise rounding modes, padded storage, invalid input, empty shapes
  and independent results.
- Review [paired timings and memory](../../../benchmarks/repeated-solves-2.35.md)
  for retained factors, whole batches and repeated factorization. The
  shared VM control documents variability in unchanged code.
- Follow the [release checklist](../../../tasks/todo-2.35.md).
