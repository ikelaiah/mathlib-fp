# Reviewing 2.22.0

[PR #93](https://github.com/ikelaiah/mathlib-fp/pull/93) extends
`TimeSeriesLib.StateSpace`. Review the [contract](../../../tasks/spec-2.22.md)
and [release checklist](../../../tasks/todo-2.22.md) together.

- Compare [2.21.0](../../reference/api/public-api-2.21.0.json) with
  [2.22.0](../../reference/api/public-api-2.22.0.json). Expect three methods,
  one result record and two fields. Preserve all 131 compatibility entries.
- Check the [backward pass](../../guides/domains/applied-numerics.md#fixed-interval-backward-pass)
  against [joint conditioning](numerical-evidence-provenance.md). Verify
  time indexing, covariance reduction, terminal equality and singular solves.
- Review the [cart example](workflow-qualification.md) for filter ownership.
  Assigning a result record shares its managed fields under Pascal assignment.
- Review [peak and retained heap](../../../benchmarks/kalman-smoothing-2.22.md)
  separately from numeric history. Check spectral and wavelet/DCT allocation
  results after the [counter extraction](../../../benchmarks/BenchmarkAllocations.pas).
- Review the [qualification report](qualification.md) for archive digests,
  platform coverage and the Windows FFT timing advisory.
