# 2.31.0 release checklist

- [x] Establish [vector baselines](../benchmarks/vector-2.31.md) and
  qualify the [calibration and log-power workflow](spec-2.31.md).
- [x] Implement eight checked real vector methods and compare the API
  against 2.30.0. Update Example 66 and the library comparison.
- [x] Add independent fixtures and targeted mutations and measure the
  effect of subnormal position on calibration.
- [x] Verify both [clean archives and artifact checksums](../docs/releases/2.31.0/qualification.md#release-checks),
  CI, offline documentation, example output and performance. Run the
  [clean Lazarus consumer](https://github.com/ikelaiah/mathlib-fp/actions/runs/53112337961).
- [x] Prepare stable metadata for [PR #105](https://github.com/ikelaiah/mathlib-fp/pull/105).
  Record checks for the updated commit on the PR.
- [ ] Complete review, merge, check main CI, tag and publish following
  [RELEASING.md](../RELEASING.md). Verify published sources, documentation,
  checksums and consumers.
