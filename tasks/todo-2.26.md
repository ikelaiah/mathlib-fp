# 2.26.0 execution checklist

- [x] Reproduce the 2.25.0 limitation and specify array shape, copying and error contracts.
- [x] Implement array construction, slicing, reshaping, arithmetic and matrix conversion.
- [x] Add tests, a runnable calibration example, output contract, selection guidance and inventory.
- [x] Check Linux, Win64 and Win32 builds and independent broadcasting results. See [engineering evidence](../benchmarks/arrays-2.26.md).
- [x] Verify the heap profile, eight targeted faults and two additive API previews in isolation.
- [x] At candidate preparation, generate the additive snapshot twice, preserve all 3,448 existing declarations and remove the unreleased unit allowance.
- [ ] Qualify clean archives, confirm package consumption and document release evidence before promotion.
- [ ] After review, finalize support and release metadata, then verify the final branch and merged commit.
- [ ] Follow [RELEASING.md](../RELEASING.md) for tagged qualification, publication and download checks.
