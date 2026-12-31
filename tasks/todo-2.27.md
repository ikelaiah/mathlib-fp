# 2.27.0 execution checklist

- [x] Reproduce the silent trial/sample mix-up with [Example 62](../examples/62_array_calibration.pas).
- [x] Compare a private Pascal prototype with NumPy and exact rational references in checked and optimized builds.
- [x] Measure storage and timing for exported, reordered and directly traversed data. See [Phase 1 results](../benchmarks/array-reductions-2.27.md).
- [ ] Specify axis validation, output shape, typed indices, first ties, zero extents, denominators and floating-point range in the public contract.
- [ ] Implement the approved reductions with unit tests and a runnable centering example. Preserve existing declarations and matrix semantics.
- [ ] Repeat numerical, storage and fault checks on the integrated implementation on Linux, Win64 and Win32. Check Lazarus consumption.
- [ ] Update the guides, library comparison, capability inventory and release evidence. Follow [RELEASING.md](../RELEASING.md) for qualification and publication.
