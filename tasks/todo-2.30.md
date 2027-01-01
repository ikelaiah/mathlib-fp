# 2.30.0 release checklist

## Numerical workstream

- [x] Reproduce the [two underflows](../docs/project/roadmap.md#a-p-value-that-disappears)
  and define [contracts and failure behavior](spec-2.30.md).
- [x] Implement the direct log paths, check noninteger shapes and rate
  scaling, test the existing inference record and update Example 7.
- [x] Check Linux profiles, heap use, independent log and ordinary grids,
  two injected log faults and compatibility with the 2.29.0 API.
- [x] Check [Win64 and Win32](https://github.com/ikelaiah/mathlib-fp/actions/runs/53087509716) using the same log references.
- [x] Verify both [CI jobs](https://github.com/ikelaiah/mathlib-fp/actions/runs/53088423006),
  [clean archives](https://github.com/ikelaiah/mathlib-fp/actions/runs/53088391965),
  [artifact checksums](https://github.com/ikelaiah/mathlib-fp/actions/runs/53090744646)
  and the offline manual on `638bcce`. Investigate the
  [Win64 FFT advisory](https://github.com/ikelaiah/mathlib-fp/actions/runs/53090861616).
- [x] Mark [PR #104](https://github.com/ikelaiah/mathlib-fp/pull/104) ready for
  review and prepare the stable metadata. Record the checks for the
  updated commit on the PR.
- [x] Merge, verify [main CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/53096743245),
  tag and [publish](https://github.com/ikelaiah/mathlib-fp/releases/tag/v2.30.0).
  Verify [tagged qualification artifacts](https://github.com/ikelaiah/mathlib-fp/actions/runs/53100276043).

## Performance workstream

- [x] Revise the [roadmap](../docs/project/roadmap.md#priorities-for-230-through-30)
  and [comparison](../docs/guides/topics/comparison.md#evaluating-mtxvec-core).
- [x] Record [vector timings and heap use](../benchmarks/vector-2.30.md),
  isolate validation costs and write the [2.31 feasibility proposal](spec-2.31.md).
- [x] Check [Windows allocations](https://github.com/ikelaiah/mathlib-fp/actions/runs/53088639637)
  and [repeat the validation experiment](https://github.com/ikelaiah/mathlib-fp/actions/runs/53089466646)
  using longer batches on Win64 and Win32.
- [ ] Independently run the [comparison panel](../benchmarks/competitive.md)
  with a licensed MtxVec installation. Record version, edition and
  distribution permissions before publishing vendor measurements.
- [ ] Extend the panel to the remaining workloads. Evaluate each proposed
  optimization against the portable implementation on supported targets.
