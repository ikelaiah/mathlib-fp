# 2.20.0 truncated PCA checklist

## Feasibility

- [x] Check the dense PCA baseline and commit the [contract and gates](spec-2.20.md) before measuring.
- [x] Implement an [isolated bounded partial fit and held-out projection](../benchmarks/TruncatedPCAPrototype.pas).
- [x] Validate residuals, spaces, variance, reconstruction, failure paths and replay in a checked build.
- [x] Compare optimized end-to-end fits on all three primary shapes and retain [raw results](../benchmarks/truncated-pca-win64-2.20.json).
- [x] Record the [Win64 feasibility decision and limits](../benchmarks/truncated-pca-2.20.md). Production code is unchanged.
- [x] Run [checked and optimized Linux jobs](https://github.com/ikelaiah/mathlib-fp/actions/runs/51175237464) and retain the [Linux report](../benchmarks/truncated-pca-linux-2.20.json).
- [x] [Replay the Linux inputs on Win64](../benchmarks/truncated-pca-win64-replay-2.20.json) and compare both platforms against the [activation criteria](../benchmarks/truncated-pca-2.20.md#cross-platform-activation-decision). Both passed all numerical gates and 3/3 primary shapes.

## After feasibility review

- [ ] Approve supported inputs, convergence and rank policy, ownership and public API.
- [ ] Generate independent offline fixtures and add focused FPCUnit tests.
- [ ] Implement the approved fit and transform with diagnostics and bounded work.
- [ ] Check parity with existing workflows, bad inputs, held-out use and mutation detection.
- [ ] Benchmark the integrated path on Windows and Linux and document limits.
- [ ] Update engineering guides, example, capability inventory, API and release evidence.
- [ ] Qualify, publish and verify the tagged release.
