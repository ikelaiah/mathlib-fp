# Release plan for mathlib-fp 2.24.0

**2.24.0 scope.** A recorder can save a streaming SOS filter and
polyphase resampler between blocks and resume from the next input in
a fresh process. [Example 60](../examples/60_streaming_dsp_checkpoints.pas)
uses both adapters. The [contract](spec-2.24.md) fixes the API and
wire format for qualification. The planned release date is 2026-12-30.

[Phase 1 passed](../benchmarks/checkpoints-2.24.md#hosted-results) on
Linux x86-64, Win64 and Win32. Both stages resumed exactly on the same
build. The [design recommendations](../benchmarks/checkpoints-2.24.md#api-review-recommendations)
retain both adapters and regenerate taps from a versioned recipe.

[Phase 3](../benchmarks/checkpoints-2.24.md#phase-3-engineering-evidence)
verified the integrated adapters on all three targets. Both archived
source formats passed the checkpoint gates. See the [candidate report](../docs/releases/2.24.0/qualification.md)
for the full qualification results.

## Why this workflow

[Example 43](../examples/43_sos_iir_filter.pas) filters sensor readings
with a cascade of second-order sections (SOS).
[Example 59](../examples/59_polyphase_resampling.pas) changes the sample
rate. A recorder using both needs to resume at the first unread input
without replaying the recording or adding a second startup transient.

In 2.23.0 the SOS filter exposes `Coefficients`, `State` and `RestoreState`.
The resampler exposes counts and delay but keeps its phase and history
private. Copying a record helps within one process. The existing
[model adapters](../docs/guides/domains/interchange.md#selected-model-persistence)
can persist a streaming FIR filter but neither of these two stages.

This is the [deferred streaming workflow](../docs/project/roadmap.md#streaming-dsp-persistence).
The GitHub review on 2026-12-30 found no open issues, PRs or milestones
and no discussion or review comments on [PR #94](https://github.com/ikelaiah/mathlib-fp/pull/94).
The case below is synthetic. There is little post-release usage evidence yet.

## Restart baseline on 2.23.0

Measured on Linux x86-64 using [tagged source 5f32431](https://github.com/ikelaiah/mathlib-fp/tree/v2.23.0),
FPC 3.2.2, `-B -O2 -Sa -FcUTF8`. The optimized `-O3` and runtime-checked
heap-traced builds reproduced the displayed values. The heap trace was clean.

1. Generate 4,801 Double samples. For zero-based i use
   `Sin(2*Pi*1000*i/48000) + 0.25*Cos(2*Pi*9000*i/48000)`.
2. Create a filter with `TDSPKit.DesignButterworthSOS(irLowPass, 4, 48000, 10000)`.
   Process the whole vector and call `TDSPKit.ResamplePolyphase(Filtered, 2, 3)`
   for the reference. Expect 3,233 samples.
3. Repeat in two blocks, splitting after K inputs. Send the first filter
   output to `TPolyphaseResampler.Create(2, 3)` via `ProcessBlock`. Keep
   the emitted samples. Do not flush at the split.
4. Recreate the SOS filter from its coefficients and restore its state.
   Process the remaining inputs. The joined filtered blocks match the
   original filtered vector byte for byte. Send the second block to a
   **fresh** resampler, then flush once. Compare every joined output at
   its original index, without alignment or trimming.
5. Repeat with only the SOS filter reset and the original resampler
   retained. Finally restore the SOS state and retain the live converter
   as the positive control.

| K | Prefix outputs | Fresh converter, before flush + tail | Peak absolute error, fresh converter | Peak absolute error, reset SOS only |
| ---: | ---: | ---: | ---: | ---: |
| 2,400 | 1,600 | 3,201 + 32 | 1.16212743 | 0.30390899 |
| 2,401 | 1,601 | 3,201 + 32 | 1.16816674 | 0.17900466 |
| 2,402 | 1,602 | 3,202 + 31 | 1.16972627 | 0.27320885 |

Every run produced 3,233 samples. Only the positive control matched
every reference bit at all three splits, with 3,201 samples before flush
and 32 on flush. At K = 2,400 the phase is already aligned, so matching
phase alone still loses filter history. At K = 2,402 the next input
produces zero outputs on the live converter and one on a fresh converter.
This experiment simulated loss of state within one process. The
[Phase 1 probe](../benchmarks/checkpoints-2.24.md#restart-experiment)
reproduced both failures across a process boundary and checked a
restart that restores both stages without replaying the prefix.

## Scope decision

| Option | Decision and reason |
| --- | --- |
| Two independent DSP checkpoints | Prioritize together. Each stage can corrupt the resumed output independently. Existing model framing and SOS accessors limit the new surface. |
| SOS only | Smaller change, but leaves the measured conversion error. If the converter cannot be restored safely, bring this narrower option back for review. |
| More FIR design or FFT optimization | Defer. The existing designer supports the measured workflow. The [longer FFT measurements](../benchmarks/resampling-2.23.md#fft-advisory) stayed below the advisory threshold. |
| General pipeline persistence | Defer. Input cursors, output commits, channel mappings, file replacement and crash recovery belong to the application. |

## Delivery sequence

1. **Feasibility (complete).** Prototype the [format](spec-2.24.md#encoding)
   outside production units. Test independent processes, hostile lengths,
   profile differences and the six existing kinds. Stop for review if
   filter regeneration changes same-profile results or requires exposing
   mutable internals.
2. **API and implementation (complete).** Freeze the [contract](spec-2.24.md) first.
   Land the adapters, focused tests, Example 60, selection guidance and
   capability inventory together. Preserve processing behavior and keep
   the core independent of interchange.
3. **Engineering evidence (complete).** Exchange fixtures across Linux x86-64, Win64
   and Win32. Verify numerical, resource, corruption and mutation results.
   Integrate the restart test into clean-archive qualification.
4. **Candidate and publication.** Follow the [execution checklist](todo-2.24.md).
   Preserve 2.23.0 as stable until publication. Review the additive
   snapshot, qualify the candidate, verify merged CI, and repeat the
   archive and consumer checks on the tag.

The [contribution gate](../docs/project/governance.md#contribution-gate-for-new-domains)
and [release process](../RELEASING.md) apply. No production change,
release branch, version bump or tag is part of planning.
