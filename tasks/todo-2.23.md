# 2.23.0 execution checklist

Follow the [release plan](plan-2.23.md) and [draft design](spec-2.23.md).
Only the baseline investigation is complete. Keep version metadata at
2.22.0 until the candidate stage.

## 1. Demonstrate feasibility

- [x] Review the deferred workflows, existing FIR and interpolation calls, GitHub backlog and [2.22.0 tag qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/52475408284).
- [x] Measure the [48 → 32 kHz baseline](plan-2.23.md#what-happens-with-2220) and reproduce the one-sample discrepancy from independent block calls.
- [ ] Build an independent fixture generator and a test-only Pascal prototype. Verify FIR response and batch/stream agreement with the zero tail first.
- [ ] Run the [acceptance cases](spec-2.23.md#acceptance-criteria) on Linux x86-64 and Win64 with FPC 3.2.2. Check count and byte arithmetic on Win32. Record actual errors, delay, phase ripple, memory and limits.
- [ ] Decide whether to proceed. Keep the public API unchanged if the numerical, storage or compatibility requirements fail.

## 2. Integrate the additive API

- [ ] Review exact signatures, return ownership, copied records, count preflight, error handling and filter limits. Record the decision and reference provenance in the spec.
- [ ] Introduce a single portable polyphase kernel for batch and streaming in the same change as FPCUnit tests, example, API documentation, selection guide and [capability inventory](../docs/reference/capabilities.json).
- [ ] Demonstrate rate conversion in Example 59. Verify passband and alias amplitudes, delay, before/after flush counts and a final success marker in the output contract.
- [ ] Lock down existing interpolation results, including endpoint and length behavior. Recheck [Example 24](../examples/24_sensor_pipeline.pas) and existing FIR and SOS callers.

## 3. Establish engineering evidence

- [ ] Record response sweeps, measured alias rejection, time and memory on matched Linux and Windows builds. Compare direct and polyphase execution with identical boundary conditions.
- [ ] Detect each targeted fault with a passing control. Add reference, fixture freshness and mutation checks to release qualification and verify their results in clean archives.
- [ ] Recheck the Windows FFT advisory with longer paired measurements. Document accuracy, heap and timing separately. Preserve all previous regression checks.

## 4. Qualify and publish

- [ ] While VERSION is 2.22.0, run `python3 tools/update_api_snapshot.py --next-minor`. Regenerate twice and confirm all 3,418 existing declaration identities and classifications survive. Review additions.
- [ ] Align candidate metadata, Lazarus package, changelog, README, versioned docs and release evidence. Keep 2.22.0 as published stable and rebuild its pages from the tag.
- [ ] Run PR CI and the [release qualification workflow](../.github/workflows/release-qualification.yml) for the reviewed SHA. Dispatch it explicitly outside `release/*`. Verify clean archives, network isolation on Linux, Win32 fallback, both Lazarus package builds, all test profiles, zero leaks, examples, documentation and artifact checksums. Compare the two enclosed documentation ZIPs against an independent build of the reviewed tree after line-ending normalization.
- [ ] After review, finalize date and support windows. Recheck CI, merge, verify the exact main commit and follow [RELEASING.md](../RELEASING.md#publish).
- [ ] Verify tag qualification, both checksummed source archives, Example 59, a clean package consumer, offline ZIP and live site. Record the publication evidence and review the following minor release separately.
