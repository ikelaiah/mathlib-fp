# mathlib-fp 2.28.0

## Convert channel-first recordings to trial matrices

`TDoubleNDArray.PermuteAxes` puts the axes of a Double array in the
order a consumer needs. [Example 64](../../../examples/64_reorder_trials.pas)
starts with [channel, sample, trial]. Calling `PermuteAxes([2,1,0])`
produces [trial, sample, channel]. The second trial now has readings
14 and 20 for channel 0. Reshaping the original buffer alone would
give the wrong mean, 4.75 in place of 17.

Each output axis names one input axis. Include every axis exactly once.
The [guide](../../guides/domains/algebra.md#reorder-array-axes) explains
cyclic orders, scalar and empty inputs, and when to keep the original
layout. A changed sequence needs one new contiguous value buffer.
Copies preserve all Double bits, including NaN payloads.

## Compatibility and evidence

The [API](../../reference/api/reference-2.28.0.md) adds one declaration
and retains all 3,479 prior declarations. Existing callers need no migration.
The supported compiler baseline remains Free Pascal 3.2.2. NumPy is only
used for independent checks.

See the [comparison](../../guides/topics/comparison.md#choosing-for-a-sensor-workflow),
[measurements](../../../benchmarks/axis-permutation-2.28.md),
[workflow](workflow-qualification.md) and [qualification](qualification.md).
