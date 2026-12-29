# mathlib-fp 2.23.0

## Filtered sample-rate conversion

Convert a recording or a sequence of uneven blocks at a fixed rate ratio.
For example, convert 48 kHz to 32 kHz with
`TDSPKit.ResamplePolyphase(Samples, 2, 3)`. In a live pipeline, use
`TPolyphaseResampler.Create(2, 3)`, call `ProcessBlock` as data arrives
and append `Flush` once at end of input. The concatenated samples match
the batch result on the same build.

The filter is causal. At this ratio, allow 16 output samples of delay
and 32 tail samples for the [4,801-sample example](workflow-qualification.md).
Use `DelaySamples` and `OutputCount` for other ratios. Each reduced factor
must be between 1 and 512. Use finite Double data and a fixed input clock.
The filter has a transition band and does not automatically trim delay.

## Compatibility

The [API reference](../../reference/api/reference-2.23.0.md) adds eight
declarations in `EngineeringLib.DSP`. Existing code can keep using
`ResampleLinear` and `ResampleRational` for endpoint interpolation.
Switching to filtered conversion changes the sample grid, length and delay.

See the [selection guide](../../guides/domains/engineering.md#filtered-sample-rate-conversion),
[numerical evidence](numerical-evidence-provenance.md) and
[qualification report](qualification.md).
