# 2.23.0 execution checklist

Follow the [release plan](plan-2.23.md) and [API contract](spec-2.23.md).
The [integrated measurements](../benchmarks/resampling-2.23.md#phase-3-integrated-measurements)
and [qualification report](../docs/releases/2.23.0/qualification.md) track the release.

## 1. Demonstrate feasibility

- [x] Review the deferred workflows, existing FIR and interpolation calls, GitHub backlog and [2.22.0 tag qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/52475408284).
- [x] Measure the [48 → 32 kHz baseline](plan-2.23.md#what-happens-with-2220) and reproduce the one-sample discrepancy from independent block calls.
- [x] Build an [independent fixture generator](../tools/generate_resampling_reference.py) and a [test-only Pascal prototype](../benchmarks/ResamplingPrototype.pas). Verify FIR response and batch/stream agreement with the zero tail first.
- [x] Run the [acceptance cases](spec-2.23.md#acceptance-criteria) on Linux x86-64 and [Win64 and Win32](https://github.com/ikelaiah/mathlib-fp/actions/runs/52508744144) with FPC 3.2.2. Check count and byte arithmetic on Win32. Record actual errors, delay, phase ripple, memory and limits.
- [x] [Proceed to design review](../benchmarks/resampling-2.23.md#decision-and-remaining-work). Preserve exact chunk invariance and measure history-copy costs before settling on storage.

## 2. Integrate the additive API

- [x] Review exact signatures, return ownership, copied records, count preflight, error handling and filter limits. Record the decision and reference provenance in the spec.
- [x] Introduce a single portable polyphase kernel for batch and streaming in the same change as FPCUnit tests, example, API documentation, selection guide and [capability inventory](../docs/reference/capabilities.json).
- [x] Demonstrate rate conversion in Example 59. Verify passband and alias amplitudes, delay, before/after flush counts and a final success marker in the output contract.
- [x] Lock down existing interpolation results, including endpoint and length behavior. Recheck [Example 24](../examples/24_sensor_pipeline.pas) and existing FIR and SOS callers.

## 3. Establish engineering evidence

- [x] Record response sweeps, measured alias rejection, time and memory on matched Linux and Windows builds. Compare direct and polyphase execution with identical boundary conditions. Profile the [192-sample slowdown at 1/512](../benchmarks/resampling-2.23.md#history-updates-at-1512).
- [x] Detect each targeted fault with a passing control. Add reference, fixture freshness and mutation checks to release qualification and verify their results in clean archives.
- [x] Recheck the Windows FFT advisory with longer paired measurements. Document accuracy, heap and timing separately. Preserve all previous regression checks.

## 4. Qualify and publish

- [x] While VERSION is 2.22.0, run `python3 tools/update_api_snapshot.py --next-minor`. Regenerate twice and confirm all 3,418 existing declaration identities and classifications survive. Review additions and retire the temporary DSP interface digest in `tools/check_docs.py` when the new baseline takes over.
- [x] Align candidate metadata, Lazarus package, changelog, README, versioned docs and release evidence. Keep 2.22.0 as published stable and rebuild its pages from the tag.
- [x] Run PR CI and the [release qualification workflow](../.github/workflows/release-qualification.yml) for the reviewed SHA. Dispatch it explicitly outside `release/*`. Verify clean archives, network isolation on Linux, Win32 fallback, both Lazarus package builds, all test profiles, zero leaks, examples, documentation and artifact checksums. Compare the two enclosed documentation ZIPs against an independent build of the reviewed tree after line-ending normalization.
- [x] Finalize the date and security support windows.
- [x] Merge [PR #94](https://github.com/ikelaiah/mathlib-fp/pull/94), verify [main CI](https://github.com/ikelaiah/mathlib-fp/actions/runs/52610225814) on `5f32431` and publish [v2.23.0](https://github.com/ikelaiah/mathlib-fp/releases/tag/v2.23.0) on 2026-12-29.
- [x] Verify both checksummed source archives, Example 59, the [package consumer and live site](https://github.com/ikelaiah/mathlib-fp/actions/runs/52613062160) and [offline documentation](https://github.com/ikelaiah/mathlib-fp/actions/runs/52611967637). The first Linux runner lost contact. Both the [independent run](https://github.com/ikelaiah/mathlib-fp/actions/runs/52618706230) and [tag qualification after retry](https://github.com/ikelaiah/mathlib-fp/actions/runs/52611967698) passed. The [artifact audit](https://github.com/ikelaiah/mathlib-fp/actions/runs/52624076716) verified 188 Linux and 189 Windows checks. Review [2.24.0](plan-2.24.md) separately.
