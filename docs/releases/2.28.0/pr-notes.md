# Reviewing 2.28.0

Review the [contract](../../../tasks/spec-2.28.md) and [implementation](../../../src/AlgebraLib.NDArrays.pas)
alongside [TestAxisPermutation](../../../tests/TestAxisPermutation.pas).
Use the [workflow](workflow-qualification.md) to check the matrix handoff.

- A reversal is its own inverse. Use [2,0,1] to check mapping direction.
- Empty inputs still require a complete order. Validation precedes the
  return for empty storage and stride multiplication follows it.
- A shared buffer is safe only when the flat order stays unchanged.
  Verify detached exports, repeated extents and negative zero.
- Inspect the [allocation and timing results](../../../benchmarks/axis-permutation-2.28.md)
  before choosing between a full reorder and a direct matrix fill.

See [qualification](qualification.md) for the archive checks.
