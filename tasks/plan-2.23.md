# Release plan for mathlib-fp 2.23.0

**Recommendation for review.** Add one opt-in, anti-aliased rational
sample-rate converter for real Double data in `EngineeringLib.DSP`. A user
should be able to convert a 48 kHz recording to 32 kHz in one call or in
uneven incoming blocks, with the same samples and a known delay. The
[test-only feasibility study](../benchmarks/resampling-2.23.md) passed on
Linux x86-64, Win64 and Win32. Review the proposed contract next.
Keep 2.22.0 stable during development.
The API, release date and publication remain open.

## Why this workflow

The [interpolation guide](../docs/guides/domains/applied-numerics.md)
already tells callers to low-pass before downsampling. The existing
[ResampleRational implementation](../src/EngineeringLib.DSP.pas) rounds
the output length up and interpolates between endpoints. It has no
anti-alias stage or phase shared across calls. A caller processing a live
stream must manage filtering, sample timing and the last partial block.

The [sensor pipeline](../examples/24_sensor_pipeline.pas) already uses
[windowed FIR design](../src/EngineeringLib.Signal.pas). Reuse it and
verify its response before building a converter. A second public FIR
designer alone would still leave timing and chunk boundaries to callers.
Defer stream persistence until the state and flush rules have seen use.
Keep fixed-lag Kalman smoothing and FFT optimization separate. There was
no open GitHub issue, PR or milestone selecting another priority at review.
The case here is a reproducible synthetic workflow, with no claim of
external demand.

## What happens with 2.22.0

Measured on Linux x86-64 with FPC 3.2.2, `-B -O2 -FcUTF8`, using
[tagged source 34b8a6c](https://github.com/ikelaiah/mathlib-fp/commit/34b8a6c554e142284162c4cff99cafd096d500c2).
Each row uses a separate unit-amplitude sinusoid. The last row measures
the unwanted 12 kHz component produced by a 20 kHz input.

| Input | Output bin | Existing interpolation | Direct FIR reference |
| --- | --- | ---: | ---: |
| 1 kHz | 1 kHz | 0.99892946 | 1.00208854 |
| 12 kHz | 12 kHz | 0.85355339 | 1.00277585 |
| 20 kHz | 12 kHz alias | 0.62940952 | 0.00098272 |

To repeat the comparison with the released calls, use zero-based indices.

1. Generate 4,801 samples of `sin(2π f n / 48000)` with f in Hz. Call
   `TDSPKit.ResampleRational(x, 2, 3)` once. The result has 3,201 samples.
   Calling it separately on the first 2,402 and last 2,399 samples yields
   1,602 + 1,600 = 3,202. Independent rounding adds one sample.
2. For the reference, put x at even indices of a zeroed 9,601-element
   array. Double the taps of
   `TSignalKit.DesignFIRLowPass(14000/96000, 96, wtHamming)`.
   Use `TSignalKit.ApplyFIRFilter` for full convolution and keep indices
   0, 3, 6, ... through the end. This produces 3,233 samples including
   the tail, with 16 output samples of delay.
3. For each output y, project samples m = 64 through 3,135 onto sine and
   cosine at the indicated bin with phase `2π binHz m / 32000`. Take
   `2 * hypot(sumCos, sumSin) / 3072`. This interior interval excludes
   startup and tail effects and contains whole cycles.

The reference uses explicit zeros and full convolution. It demonstrates
the filtering benefit for these inputs. An independent oracle must still
validate the coefficients, phase and bounded streaming implementation.

## Delivery decisions

| Stage | Deliverable and decision |
| --- | --- |
| 1. Feasibility | Reproduce the measurements, validate the existing FIR and compare a test-only polyphase prototype to an independent oracle on Linux and Windows. Stop if the [numerical and storage criteria](spec-2.23.md#acceptance-criteria) fail. |
| 2. Integration | Review and freeze the additive API, then land the portable kernel, tests, selection guidance and runnable workflow together. Share one state machine between batch and streaming. |
| 3. Engineering | Demonstrate chunk invariance, bounded memory and failure recovery. Measure response, time and heap use. Report results before requesting candidate status. |
| 4. Candidate | Review an additive snapshot against 2.22.0, update candidate metadata and qualify one identified commit on both hosted targets. |
| 5. Publication | After review, verify CI on the merged commit, tag that exact commit and check the published downloads, documentation and tagged qualification. |

Use the [draft design](spec-2.23.md), [execution checklist](todo-2.23.md)
and [contribution gate](../docs/project/governance.md#contribution-gate-for-new-domains).
If the prototype cannot meet the criteria, document the failing case and
revisit scope before changing production code or version metadata.

## Release baseline and carry-over

[2.22.0](https://github.com/ikelaiah/mathlib-fp/releases/tag/v2.22.0)
passed [tag qualification](https://github.com/ikelaiah/mathlib-fp/actions/runs/52475408284)
with 183 Linux and 184 Windows checks. Preserve the existing 1,142 tests
per build profile, 59 examples, 40 output contracts and the full
[API baseline](../docs/reference/api/public-api-2.22.0.json). Review
changes to those counts explicitly.

The [Windows FFT measurement](https://github.com/ikelaiah/mathlib-fp/actions/runs/52477348833/job/162343237051)
averaged 6.4 ms versus 3.0 ms per warmed call over five iterations.
Repeat the comparison with longer paired measurements on one host and
record timer resolution. Keep the existing advisory threshold and
mandatory accuracy and storage limits. The resampler uses time-domain
FIR filtering and needs no FFT change. The initial evidence check used
the candidate documentation count. The [corrected check](https://github.com/ikelaiah/mathlib-fp/actions/runs/52477523958)
verified all 681 stable entries. Derive the expected paths from the
reviewed tree for each qualification run.
