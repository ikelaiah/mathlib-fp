# 2.27.0 execution checklist

- [x] Reproduce the silent trial/sample mix-up with [Example 62](../examples/62_array_calibration.pas).
- [x] Compare a private Pascal prototype with NumPy and exact rational references in checked and optimized builds.
- [x] Measure storage and timing for exported, reordered and directly traversed data. See [Phase 1 results](../benchmarks/array-reductions-2.27.md).
- [x] Specify axis validation, output shape, typed indices, first ties, zero extents, denominators and floating-point range in the [public contract](spec-2.27.md).
- [x] Implement reductions with [unit tests](../tests/TestArrayReductions.pas) and a runnable [centering example](../examples/63_center_trials.pas). Preserve existing declarations and matrix semantics.
- [x] Run the [public API comparison](../benchmarks/array-reductions-2.27.md#phase-2-public-api-checks) on Linux x86-64.
- [x] Update the guides, library comparison and development capability inventory.
- [x] Measure [integrated storage, timings and fault detection](../benchmarks/array-reductions-2.27.md#phase-3-engineering-evidence) on Linux, Win64 and Win32.
- [x] Repeat reference checks and build Example 63 through clean Lazarus profiles on [both Windows targets](https://github.com/ikelaiah/mathlib-fp/actions/runs/52911259147).
- [x] Regenerate the candidate API snapshot, remove the temporary interface hash allowance and prepare [candidate evidence](../docs/releases/2.27.0/qualification.md).
- [x] Verify hosted CI, qualification and both archive bundles for the candidate commit before review.
- [x] Mark [PR #100](https://github.com/ikelaiah/mathlib-fp/pull/100) ready for review and prepare stable metadata and security support dates.
- [ ] Verify the final branch artifacts and the merged commit before tagging.
- [ ] Follow [RELEASING.md](../RELEASING.md) for tagged qualification, publication and download checks.
