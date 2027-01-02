# 2.35.0 release checklist

- [x] Review existing factor reuse and fix the [study protocol](spec-2.35.md).
- [x] Compare [baseline and prototype costs](../benchmarks/repeated-solves-2.35.md),
  allocations, scaled residuals and sensitivity.
- [x] Optimize Double substitution on Linux x86-64 and Win64 behind the
  existing LU and Cholesky factor interfaces. Retain the indexed fallback.
- [x] Verify [integrated performance](https://github.com/ikelaiah/mathlib-fp/actions/runs/53253053412),
  rounding parity, diagnostics, failure recovery and independent results.
- [x] Add [Example 69](../examples/69_repeated_solves.pas), usage guidance
  and a [comparison note](../docs/guides/topics/comparison.md).
- [x] Prepare 2.35.0 release metadata, versioned documentation and banner.
- [x] Verify [clean archives](../docs/releases/2.35.0/qualification.md#archive-verification)
  and the [Lazarus consumer](https://github.com/ikelaiah/mathlib-fp/actions/runs/53291462109).
  Record final checks on [PR #115](https://github.com/ikelaiah/mathlib-fp/pull/115).
- [ ] Merge, verify main CI, tag, publish and verify downloads and documentation.
