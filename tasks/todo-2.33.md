# 2.33.0 release checklist

- [x] Freeze the [feasibility criteria](spec-2.33.md). Compare blocked
  and paired Pascal, SSE2 and AVX2 on Linux x86-64 and Win64.
- [x] Check [native results, fallback and CPU emulation](../benchmarks/avx2-2.33.md),
  allocations, heap traces and the large FFT timing change.
- [x] Design and test opt-in integration through the public APIs. Keep
  default, SSE2 and unsupported-host behavior compatible.
- [x] Check serial and parallel parity, custom tiling, views, exceptions
  and forced dispatch failures. Measure integrated calls and retain raw
  samples. Seek evidence on another CPU family.
- [x] Update the performance manifest timer description, user guides,
  library comparison, API snapshot, release notes and roadmap.
- [x] Verify [clean archives](../docs/releases/2.33.0/qualification.md#archive-verification)
  and the [Lazarus consumer](https://github.com/ikelaiah/mathlib-fp/actions/runs/53202579851).
  Record final checks on [PR #111](https://github.com/ikelaiah/mathlib-fp/pull/111).
- [ ] Follow [RELEASING.md](../RELEASING.md) for publication and verification.
