# 2.20.0 truncated PCA checklist

## Feasibility

- [x] Check the dense PCA baseline and commit the [contract and gates](spec-2.20.md) before measuring.
- [ ] Implement an isolated bounded partial fit and reusable held-out projection.
- [ ] Validate residuals, spaces, variance, reconstruction, failure paths and replay in a checked build.
- [ ] Compare optimized end-to-end fits on all three primary shapes and retain raw results.
- [ ] Record the activation decision, limits and unchanged production tree.

## After feasibility review

- [ ] Approve supported inputs, convergence and rank policy, ownership and public API.
- [ ] Generate independent offline fixtures and add focused FPCUnit tests.
- [ ] Implement the approved fit and transform with diagnostics and bounded work.
- [ ] Check parity with existing workflows, bad inputs, held-out use and mutation detection.
- [ ] Benchmark the integrated path on Windows and Linux and document limits.
- [ ] Update engineering guides, example, capability inventory, API and release evidence.
- [ ] Qualify, publish and verify the tagged release.
