# 2.18.0 release checklist

Contracts and budgets: [specification](spec-2.18.md).

## Design

- [x] Demonstrate the workflow limited by the published Haar transform.
- [x] Prototype filters, periodic boundary handling, and DCT-II/III scaling.
- [x] Review and freeze public names, defaults, conventions, and layout.

## Reference evidence

- [x] Add a standard-library generator for filter, wavelet, and DCT fixtures.
- [x] Compare derived filters with published Daubechies tables and record the source.
- [x] Reproduce the evidence table from the generator.

Run `python tools/generate_wavelet_dct_fixtures.py --check` to verify the
[Pascal fixtures](../tests/WaveletDCTFixtures.inc) and both compression rows.
Omit `--check` to regenerate. All 30 low-pass taps match the
[Hatano tables](../tools/daubechies_reference.txt) at 61 significant digits
truncated toward zero and round to the same binary64 values.
The input arrays also serve as coefficients for the independent inverse
fixtures. The 65,536-sample round trips and input-class sweeps belong in
the Pascal tests.

## DCT

- [x] Implement `TDCTPlan` on `TFFTPlan`.
- [x] Pass the direct oracle, fixtures, round trip, and energy checks, including Bluestein lengths.
- [x] Verify errors, aliasing, busy guard, storage ceiling, and zero warm allocations.

[Spectral tests](../tests/TestSpectralPlans.pas) passed on FPC 3.2.2 with
checks enabled on Win64 and Win32. Both directions and normalizations met
the `1e-12` relative L2 budget against the direct sums and
fixtures through N=1009. In-place round trips and orthonormal energy
checks passed through N=65536. Warm calls allocated nothing at N=64 and
N=97. The Win64 heap-traced spectral suite reported zero unfreed blocks.
The optimized Win64 suite passed all 1,110 tests.

## Wavelets

- [x] Implement `TWaveletPlan` for Haar, Db2, Db4, and Db8.
- [x] Pass fixtures, round trip, energy, vanishing-moment, and short-length wrap checks.
- [x] Verify Haar parity and that `HaarTransform` results are unchanged.
- [x] Verify errors, aliasing, busy guard, storage ceiling, and zero warm allocations.

All 19 [spectral tests](../tests/TestSpectralPlans.pas) passed on checked
Win64 and Win32 with FPC 3.2.2. Analysis and synthesis matched 44 fixture
cases, including Db8 at N=2. Round trips and energy met the
`1e-13` budgets through N=65536. Full-depth Haar matched the unchanged
2.17.0 `HaarTransform` in both directions at N=2, 4, 8, 1024 and 65536.
Warm calls allocated nothing across the tested families and depths.
The heap-traced Win64 spectral suite reported zero unfreed blocks.
The optimized Win64 suite passed all 1,115 tests.

## Integration

- [x] Review budgets against Win64, Win32, and Linux results, then freeze them.
- [x] Add mutation tests for scaling, sign, tap order, and boundary wrap.
- [x] Add the compression example with an output contract.
- [x] Update the engineering and applied-numerics guides, capability inventory, and comparison page.
- [x] Record construction and warm-call timing and memory at named sizes.
- [x] Preserve the 2.17.0 API snapshot and generate the 2.18.0 snapshot and reference.
- [x] Align version metadata and write the release documents.

The [measured maxima](spec-2.18.md#numerical-budgets) support all four
original limits. Win64, Win32 and Linux each passed 1,115 tests.

Run `python tools/run_numerical_mutation.py --family wavelet_dct` for the
[four isolated faults](../docs/releases/2.18.0/numerical-evidence.json). Each mutant
compiled and failed the corresponding DCT or wavelet fixture test on Win64.
[Example 55](../examples/55_wavelet_dct_compression.pas) reproduced all ten
errors to six decimals in the [output contract](../examples/output-contracts.json).

The [benchmark report](../benchmarks/wavelet-dct-2.18.md) records three runs
of 15 configurations per target on Win64 and Win32. Every measured warm
batch allocated zero blocks. The [2.18 API snapshot](../docs/reference/api/public-api-2.18.0.json)
and [reference](../docs/reference/api/reference-2.18.0.md) add 33 DSP
declarations and retain all 3,352 existing declarations unchanged.
Regenerate the current snapshot with `python tools/update_api_snapshot.py`.
The 2.17.0 snapshot and reference remain frozen.

## Release

- [x] Pass full local qualification: normal, optimized, checked, heap-traced, and Win32.
- [x] Pass hosted Linux and Windows CI and clean-archive qualification.
- [x] Publish and verify the checksummed release archives.
- [x] Move the roadmap's **Next release** marker.

[PR #89](https://github.com/ikelaiah/mathlib-fp/pull/89) merged as `9be5b83`.
[Main CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/50166071804)
passed on Linux and Windows before tagging [v2.18.0](https://github.com/ikelaiah/mathlib-fp/releases/tag/v2.18.0).
The [qualification record](../docs/releases/2.18.0/qualification.md) includes
the verified source and documentation checksums. The [roadmap](../docs/project/roadmap.md)
now lists 2.19.0 as the next release.
