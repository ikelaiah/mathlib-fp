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
- [x] Verify [main CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/53214571737)
  on `e19be56` and [publish v2.33.0](https://github.com/ikelaiah/mathlib-fp/releases/tag/v2.33.0)
  on 1 January 2027. Check the [banner](../.github/release-banners/v2.33.0.png)
  on the public release page and verify both source downloads against the tag.

## Publication checks

See [PR #111](https://github.com/ikelaiah/mathlib-fp/pull/111) for the
verification record, including the [tagged qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/53216173571),
[Win64 package consumers](https://github.com/ikelaiah/mathlib-fp/actions/runs/53216199608)
and [manual deployment](https://github.com/ikelaiah/mathlib-fp/actions/runs/53216173642).
