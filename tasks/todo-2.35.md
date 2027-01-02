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
- [x] Merge PR #115 and verify [main CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/53298150447)
  on [`4ad8eab`](https://github.com/ikelaiah/mathlib-fp/commit/4ad8eab34cddc5780cd63933155599e85411798d) before tagging.
- [x] Publish [v2.35.0](https://github.com/ikelaiah/mathlib-fp/releases/tag/v2.35.0) and verify the banner,
  checksums, both source archives, GitHub ZIP and [Win64 package consumers](https://github.com/ikelaiah/mathlib-fp/actions/runs/53299144540).
- [x] Verify the [deployed manual](https://github.com/ikelaiah/mathlib-fp/actions/runs/53299109738)
  and all 605 offline downloads across 49 versions. See
  [tag qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/53299109674) and
  [the release record](https://github.com/ikelaiah/mathlib-fp/pull/115) for evidence and checksums.
