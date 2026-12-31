# mathlib-fp 2.29.0

## Estimate a baseline and spread across trials

[Example 65](../../../examples/65_channel_statistics.pas) stores readings
in [trial, channel, sample] order. Use `A.Mean([0,2], True)` for a
mean per channel with shape [1,channels,1]. Subtract it from the input
to preserve changes between trial means. Use `A.PopulationVariance([0,2])`
for the variance across all readings of each channel. Channel 0 has
variance 45. Averaging trial variances gives 9 and loses the variation
between trial means.

Six `TDoubleNDArray` methods now accept a list of axes. They are
`Sum`, `Mean`, `PopulationVariance`, `SampleVariance`,
`PopulationStandardDeviation` and `SampleStandardDeviation`.
The [guide](../../guides/domains/algebra.md#reduce-multiple-axes)
explains how to choose an axis list and retain the reduced dimensions.

## Compatibility and limits

The [API](../../reference/api/reference-2.29.0.md) retains all 3,480
previous declarations. Integer-axis calls continue to work. Use a
nonempty list of distinct zero-based axes and finite values.
Each sample statistic requires at least two observations per group.
Extrema and their indices still use a single axis.

The implementation requires no new runtime dependencies. It reads
separated axes without allocating a full copy of the input. Timing
depends on layout and the number of blocks. See the [measurements](../../../benchmarks/multi-axis-2.29.md#engineering-results),
[Pascal library comparison](../../guides/topics/comparison.md#choosing-for-a-sensor-workflow),
[worked example](workflow-qualification.md) and [qualification](qualification.md).
