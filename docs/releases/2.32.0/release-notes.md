# mathlib-fp 2.32.0 release candidate

## Read a channel without copying it

`TRealVectorView.Channel` selects one sensor in an interleaved Double
recording. `Slice` supports forward and reverse strides. Compute `Sum`,
`Mean` and `Norm2` directly. Use `ScaleInto` for a separate calibrated
output, `CopyInto` for an existing buffer or `ToVector` for a snapshot.
[Example 67](../../../examples/67_strided_channels.pas) reports the middle
sensor of a three-channel recording.

The view retains its source array. Writes through other aliases remain
visible. Even a small view can keep the entire recording alive.
Both output procedures reject overlap with the source. See the
[guide](../../guides/domains/algebra.md#read-interleaved-channels)
for bounds and lifetime rules.

## Choosing a layout

The [channel study](../../../benchmarks/channel-2.32.md) measured no
allocations for direct sums. A gathered channel of 262,144 samples
requires 2 MiB of sample storage. Gathering once can still be faster
for several passes over widely spaced samples.

The [API reference](../../reference/api/reference-2.32.0.md) retains all
3,496 declarations from 2.31.0. No new runtime or CPU requirement applies.
See [qualification](qualification.md) for the release checks.
