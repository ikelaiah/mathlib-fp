# 2.27.0 plan — Reduce a sensor array along one axis

## Center each channel within each trial

[Example 62](../examples/62_array_calibration.pas) calibrates readings of shape
[2, 2, 3] in trial, sample, channel order. The next step is to subtract
each trial's channel means from its samples. On 2.26.0, a caller can export
a copy with `ToArray` and gather each channel into a buffer for
`TStatsKit.Mean`. A loop using `ValueAt` also works without a full export.

The two means for channel zero are 5 and 17. Keeping the sample axis at
extent one gives [2, 1, 3]. Broadcasting then centers the second trial's
first reading at 14 − 17 = −3. Dropping the sample axis yields [2, 3].
Since trial and sample counts happen to match, subtraction still succeeds
but uses the first trial's mean and returns 14 − 5 = 9.

## Recommendation after Phase 1

Proceed with a single explicit, zero-based axis and a `KeepDims` option.
The [feasibility study](../benchmarks/array-reductions-2.27.md) supports
direct strided traversal of the immutable buffer, compensated summation
and corrected two-pass variance. No change to the existing statistics
or matrix APIs is needed.

- Support sum, mean, minimum and maximum. Return the first axis index for
  tied extrema. Decide how to carry the output shape with `SizeInt` indices.
- Name population and sample operations explicitly for both variance and
  standard deviation. Existing [statistics helpers](../src/StatsLib.Stats.pas)
  use different denominators for `Variance` and `StandardDeviation`.
- Define the empty and singleton cases before implementation. Check the
  output size independently when removing a zero extent.
- Decide how to handle nonfinite inputs, intermediate overflow, tiny
  deviations and the case where a mean fits but its sum overflows.
- Defer axis tuples and general permutations. Moving the selected axis
  to the end by copying used an extra full input buffer in the probe.
  A public transpose needs a separate use case and ownership contract.

The [checklist](todo-2.27.md) tracks the remaining design and verification
work. The released API and downloads remain at 2.26.0.
