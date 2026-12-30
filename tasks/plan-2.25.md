# mathlib-fp 2.25.0 development plan

**2.25.0 scope.** [Development checks](../benchmarks/fir-2.25.md) passed on Linux x86-64,
Win64 and Win32. Try [Example 61](../examples/61_fir_response.pas) or
see the [library comparison](../docs/guides/topics/comparison.md#choosing-for-a-sensor-workflow).

## Select a cutoff in hertz and verify it before filtering

The [roadmap](../docs/project/roadmap.md#windowed-low-pass-fir-design)
calls for a bounded design, measured response and a batch/stream check.
The GitHub backlog had no open issues, PRs or milestones on 2026-12-30.
This proposal follows a reproducible problem in the existing guide.

At 48 kHz, a user following the 2.24.0 guide to select 20% of Nyquist
could pass 0.2 to `TSignalKit.DesignFIRLowPass`. That selects 9,600 Hz.
The intended 4,800 Hz requires 0.1 cycles per sample. A 65-tap Hamming
filter on 2.24.0 gave gains of 0.49894106 and 0.00002029 respectively
at 9,600 Hz on Linux x86-64. The existing method takes an order,
rounds odd orders up, and has no companion FIR response query in hertz.

Reuse the existing windowed-sinc kernel and allow the user to request
an exact length and measure gain and phase at arbitrary frequencies.
Keep the converter recipe, low-level designers and stored models intact.
See the [contract](spec-2.25.md) and [checklist](todo-2.25.md).
The planned release date is 2026-12-30. See the [qualification results](../docs/releases/2.25.0/qualification.md).
