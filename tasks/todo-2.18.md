# 2.18.0 release checklist

Contracts and budgets: [specification](spec-2.18.md).

## Design

- [x] Demonstrate the workflow limited by the published Haar transform.
- [x] Prototype filters, periodic boundary handling, and DCT-II/III scaling.
- [x] Review and freeze public names, defaults, conventions, and layout.

## Reference evidence

- [ ] Add a standard-library generator for filter, wavelet, and DCT fixtures.
- [ ] Compare derived filters with published Daubechies tables and record the source.
- [ ] Reproduce the evidence table from the generator.

## DCT

- [ ] Implement `TDCTPlan` on `TFFTPlan`.
- [ ] Pass the direct oracle, fixtures, round trip, and energy checks, including Bluestein lengths.
- [ ] Verify errors, aliasing, busy guard, storage ceiling, and zero warm allocations.

## Wavelets

- [ ] Implement `TWaveletPlan` for Haar, Db2, Db4, and Db8.
- [ ] Pass fixtures, round trip, energy, vanishing-moment, and short-length wrap checks.
- [ ] Verify Haar parity and that `HaarTransform` results are unchanged.
- [ ] Verify errors, aliasing, busy guard, storage ceiling, and zero warm allocations.

## Integration

- [ ] Review budgets against Win64, Win32, and Linux results, then freeze them.
- [ ] Add mutation tests for scaling, sign, tap order, and boundary wrap.
- [ ] Add the compression example with an output contract.
- [ ] Update the engineering and applied-numerics guides, capability inventory, and comparison page.
- [ ] Record construction and warm-call timing and memory at named sizes.
- [ ] Preserve the 2.17.0 API snapshot and generate the 2.18.0 snapshot and reference.
- [ ] Align version metadata and write the release documents.

## Release

- [ ] Pass full local qualification: normal, optimized, checked, heap-traced, and Win32.
- [ ] Pass hosted Linux and Windows CI and clean-archive qualification.
- [ ] Publish and verify the checksummed release archives.
- [ ] Move the roadmap's **Next release** marker.
