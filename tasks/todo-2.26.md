# 2.26.0 execution checklist

- [x] Reproduce the 2.25.0 limitation and specify array shape, copying and error contracts.
- [x] Implement array construction, slicing, reshaping, arithmetic and matrix conversion.
- [x] Add tests, a runnable calibration example, output contract, selection guidance and inventory.
- [x] Check Linux, Win64 and Win32 builds and independent broadcasting results. See [engineering evidence](../benchmarks/arrays-2.26.md).
- [x] Verify the heap profile, eight targeted faults and two additive API previews in isolation.
- [x] At candidate preparation, generate the additive snapshot twice, preserve all 3,448 existing declarations and remove the unreleased unit allowance.
- [x] Qualify clean archives, confirm package consumption and document [release evidence](../docs/releases/2.26.0/qualification.md).
- [x] Mark [PR #99](https://github.com/ikelaiah/mathlib-fp/pull/99) ready for review and finalize the release date and security support window.
- [ ] Verify final branch artifacts and the merged commit before tagging.
- [ ] Follow [RELEASING.md](../RELEASING.md) for tagged qualification, publication and download checks.
