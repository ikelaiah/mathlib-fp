# 2.20.0 truncated PCA checklist

## Feasibility

- [x] Check the dense PCA baseline and commit the [contract and gates](spec-2.20.md) before measuring.
- [x] Implement an [isolated bounded partial fit and held-out projection](../benchmarks/TruncatedPCAPrototype.pas).
- [x] Validate residuals, spaces, variance, reconstruction, failure paths and replay in a checked build.
- [x] Compare optimized end-to-end fits on all three primary shapes and retain [raw results](../benchmarks/truncated-pca-win64-2.20.json).
- [x] Record the [Win64 feasibility decision and limits](../benchmarks/truncated-pca-2.20.md). Production code is unchanged.
- [x] Run [checked and optimized Linux jobs](https://github.com/ikelaiah/mathlib-fp/actions/runs/51175237464) and retain the [Linux report](../benchmarks/truncated-pca-linux-2.20.json).
- [x] [Replay the Linux inputs on Win64](../benchmarks/truncated-pca-win64-replay-2.20.json) and compare both platforms against the [activation criteria](../benchmarks/truncated-pca-2.20.md#cross-platform-activation-decision). Both passed all numerical gates and 3/3 primary shapes.

## Phase 2 implementation

- [x] Finalize [supported inputs, rank and convergence policy, ownership and public API](spec-2.20.md#phase-2-public-contract).
- [x] Generate the [analytic offline fixture](../tests/TruncatedPCAFixtures.inc) and add [eight FPCUnit tests](../tests/TestTruncatedPCA.pas).
- [x] Implement the opt-in fit and transform with training means, variance, residuals and a shared iteration budget. Keep both existing PCA entry points unchanged.
- [x] Check full-PCA compatibility, bad inputs, held-out projections, replay and missed leading directions. All 1,124 tests passed on checked and optimized Win64 and optimized Win32. The Win64 heap trace had zero unfreed blocks.
- [x] Check the public calls against NumPy full SVD in [checked and optimized runs](spec-2.20.md#phase-2-verification). All 20 cases met the expected accuracy or failure policy on Win64.

## Remaining integration and release work

- [ ] Verify mutation detection for numerical, convergence and validation faults.
- [ ] Benchmark the integrated path on Windows and Linux and document limits.
- [ ] Update engineering guides, example, capability inventory, API and release evidence.
- [ ] Qualify, publish and verify the tagged release.
