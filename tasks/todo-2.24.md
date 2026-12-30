# 2.24.0 execution checklist

The [release plan](plan-2.24.md) covers streaming DSP checkpoints.
[Phase 1 passed](../benchmarks/checkpoints-2.24.md) on all three targets.
[Phase 2](../benchmarks/checkpoints-2.24.md#phase-2-integration) implements
the [contract](spec-2.24.md). [Phase 3 evidence](../benchmarks/checkpoints-2.24.md#phase-3-engineering-evidence)
is complete. **Phase 4 is in progress.** The [candidate report](../docs/releases/2.24.0/qualification.md)
records the verified commit and both source receipts.

## Planning evidence

- [x] Verify [2.23.0](https://github.com/ikelaiah/mathlib-fp/releases/tag/v2.23.0), review its [qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/52611967698), check the GitHub backlog and review [deferred work](../docs/project/roadmap.md#streaming-dsp-persistence).
- [x] Inspect the six existing model kinds, SOS state accessors and private converter history. Reproduce the [restart discrepancy](plan-2.24.md#restart-baseline-on-2230) with the released APIs.

## 1. Demonstrate feasibility

- [x] Reproduce the baseline in a test harness. Save two sequential objects at a known split, exit, resume from the suffix in a new process and compare against a third uninterrupted run. Never replay the prefix in the reader.
- [x] Prototype in an isolated test build. Check that canonical history order, phase, fresh/started/closed states and regenerated taps preserve every sample. Confirm the aligned and misaligned splits, signed zero, open counts, tail and delay.
- [x] Generate independent canonical bytes for both new kinds. Preserve [legacy fixtures](../tests/TestPredictionPersistence.pas) and add any missing coverage of kinds 1–6. Exercise partial reads, concatenated streams, valid-checksum invalid fields, cap arithmetic and rejected loads on Win32.
- [x] Repeat on Linux x86-64, Win64 and Win32 with FPC 3.2.2. Compare same-profile results exactly and exchange files across targets. Record drift, byte sizes and peak heap. Review the [acceptance criteria](spec-2.24.md#acceptance-criteria) before selecting the final representation. If a gate fails, document the case and reconsider the design or scope.

## 2. Freeze and implement the API

- [x] Decide names, core export and restore boundaries, filter revision policy, wire identifiers, element caps, error mapping and supported platform tolerances. Keep existing processing and model formats compatible.
- [x] Integrate the two adapters, FPCUnit tests, independent fixtures, guide updates, API documentation and [capability inventory](../docs/reference/capabilities.json) in one change. Keep serialization optional.
- [x] Add Example 60 with a self-contained default run and explicit write/resume modes. Check the 2,402-input split, 1,602 prefix outputs, 3,201 total before flush, 32 tail samples, exact replay and final success marker. Cover the separate processes in automation.

## 3. Establish engineering evidence

- [x] Check every targeted fault with a passing control. Include fixture regeneration, old-reader compatibility for existing kinds and cross-process replay in qualification from both clean archives.
- [x] Measure checkpoint bytes, peak heap, allocations and save/load latency separately. Check bounded storage at fixed configuration with increasing recording duration. Preserve existing performance, rollback, FIR, SOS and resampling tests.
- [x] Verify all prior examples and output contracts, particularly [43](../examples/43_sos_iir_filter.pas), [51](../examples/51_prediction_persistence.pas) and [59](../examples/59_polyphase_resampling.pas). Report any changes relative to 1,154 tests, 60 examples and 41 contracts. The [Linux integration run](../benchmarks/checkpoints-2.24.md#phase-2-integration) passed 1,163 tests, 61 examples and 42 contracts. [Hosted checks](https://github.com/ikelaiah/mathlib-fp/actions/runs/52659974905) repeated the full set on Win64. Win32 passed 1,163 tests and Example 60 in memory and across processes.

The [audit](https://github.com/ikelaiah/mathlib-fp/actions/runs/52661581856)
verified the retained logs. All six exchange directions passed. See
[the regression notes](../benchmarks/checkpoints-2.24.md#regression-checks)
for the variable dense multiplication timing advisory.

## 4. Qualify and publish

- [x] Recheck the automatic/portable dense multiplication ratio on candidate runners. Retain the existing 1.50 advisory threshold. Linux measured 1.07 and Win64 measured 0.76.
- [x] With VERSION still at 2.23.0, run `python3 tools/update_api_snapshot.py --next-minor` twice. Verify identical output and preserve all 3,426 [declaration identities and classifications](../docs/reference/api/public-api-2.23.0.json).
- [x] Retire the two temporary interface digests in `tools/check_docs.py` when the 2.24.0 snapshot takes over. Promote the unreleased inventory entry with its numerical evidence. Align candidate metadata, package, README, changelog, guides and release evidence. Rebuild prior documentation from tags. Preserve 2.23.0 as published stable.
- [x] Run PR CI and [release qualification](../.github/workflows/release-qualification.yml) for [candidate 5063090](https://github.com/ikelaiah/mathlib-fp/commit/506309086e70f4e22a0344077451afb85c1e81ff). Verify source receipts, Linux network isolation, Windows packages, Win32 fallback, full profiles, zero leaks, examples and evidence checksums. Compare both enclosed documentation ZIPs with an independent build.
- [x] Set the planned date and update the security support window for 2.23.x.
- [ ] Complete review, verify final branch checks, merge and verify CI on the exact main commit before following [RELEASING.md](../RELEASING.md#publish).
- [ ] Audit tagged qualification and all downloads. Run the quick start, the restart workflow and a clean package consumer from released sources. Verify the offline ZIP and live site before closing the checklist.
