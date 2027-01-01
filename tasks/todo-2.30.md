# 2.30.0 candidate checklist

## Numerical workstream

- [x] Reproduce the [two underflows](../docs/project/roadmap.md#a-p-value-that-disappears)
  and define [contracts and failure behavior](spec-2.30.md).
- [x] Implement the direct log paths, check noninteger shapes and rate
  scaling, test the existing inference record and update Example 7.
- [x] Check Linux profiles, heap use, independent log and ordinary grids,
  two injected log faults and compatibility with the 2.29.0 API.
- [x] Check [Win64 and Win32](https://github.com/ikelaiah/mathlib-fp/actions/runs/53087509716) using the same log references.
- [ ] Check both hosted CI jobs, release-branch archive qualification,
  performance flags, evidence checksums and offline documentation.
- [ ] Complete review, stable metadata, main CI, tagging and publication
  per [RELEASING.md](../RELEASING.md). Verify tagged source downloads,
  package consumers, live documentation and all published checksums.

## Performance workstream

- [x] Revise the [roadmap](../docs/project/roadmap.md#priorities-for-230-through-30)
  and [comparison](../docs/guides/topics/comparison.md#evaluating-mtxvec-core).
- [x] Record [vector timings and heap use](../benchmarks/vector-2.30.md),
  isolate validation costs and write the [2.31 feasibility proposal](spec-2.31.md).
- [ ] Independently run the [comparison panel](../benchmarks/competitive.md)
  with a licensed MtxVec installation. Record version, edition and
  distribution permissions before publishing vendor measurements.
- [ ] Extend the panel to the remaining workloads. Evaluate each proposed
  optimization against the portable implementation on supported targets.
