# 2.29.0 plan — Statistics across multiple array axes

**Scope.** Implement one operation family on immutable
`TDoubleNDArray` values. Compute a sum, mean, population or sample
variance, or the corresponding standard deviation over a caller-supplied
set of axes. The first workflow uses all trials and samples to estimate
one baseline and spread per sensor channel. Keep the channel means
aligned for subtraction from the original recording.

[2.28.0](../docs/releases/2.28.0/release-notes.md) is the comparison
baseline. The [feasibility study](../benchmarks/multi-axis-2.29.md) supports
the [six public overloads](spec-2.29.md).

## Why this workflow

The [comparison guide](../docs/guides/topics/comparison.md#current-limitations-of-mathlib-fp)
identifies the one-axis limit. [Example 63](../examples/63_center_trials.pas)
centers each trial independently. That removes shifts between trials.
A single channel baseline preserves those shifts for later analysis.

Three existing approaches set the bar for a new API.

- If the selected axes are adjacent, collapse them with `Reshape`
  and use a [single-axis reduction](spec-2.27.md). This can share the
  original values and is the simplest case to keep fast.
- For separated axes, [permutation](spec-2.28.md) followed by reshape
  gives a correct reference. Moving the values requires another full
  buffer. The [2.28 study](../benchmarks/axis-permutation-2.28.md)
  measured 8,388,928 extra bytes for one 8 MiB reversal on Linux.
  Measure the actual orders below independently.
- Chaining means works for equal group sizes in exact arithmetic.
  Averaging variances loses the contribution from different group means.
  A matrix extraction helper would simplify one trial, but this workflow
  needs every trial and only a few output values.

## Reproduce on v2.28.0

Use [Example 64](../examples/64_reorder_trials.pas) after calibration.
Set `A := Calibrated.PermuteAxes([2,0,1])` to obtain
[trial, channel, sample]. Equivalently construct `A` directly.

```pascal
A := TDoubleNDArray.FromValues([2,3,2],
  [2,8, 2,5, 1.5,3, 14,20, 8,11, 4.5,6]);
Rows := A.PermuteAxes([1,0,2]).Reshape([3,4]);
Means := Rows.Mean(1);
Centered := A.Subtract(Means.Reshape([1,3,1]));
```

All four variables have type `TDoubleNDArray` in `AlgebraLib.NDArrays`.
Read each row statistic at `ValueAt([c])`. Each row has four readings.

| Channel | Readings | Mean | Population variance | Sample variance | Mean of trial population variances |
| ---: | --- | ---: | ---: | ---: | ---: |
| 0 | 2, 8, 14, 20 | 11 | 45 | 60 | 9 |
| 1 | 2, 5, 8, 11 | 6.5 | 11.25 | 15 | 2.25 |
| 2 | 1.5, 3, 4.5, 6 | 3.75 | 2.8125 | 3.75 | 0.5625 |

For channel 0, `A.PopulationVariance(2).Mean(0)` gives 9.
The trial means 5 and 17 have population variance 36, giving 45 in
total for these equally sized trials. Directly reshaping A to [3,4]
mixes channels and gives a first mean of 4.25. After correct centering,
the first readings of channel 0 are −9 and 3 in trials 0 and 1.

On Linux x86-64, FPC 3.2.2 at `-O3` and `-Cr -Co -Ci -Sa -gl -gh`
reproduced the table and all 12 centered values on v2.28.0. The checked
run reported zero unfreed blocks. These results establish the current
workaround. They measure no proposed implementation.

## Contract to evaluate

- Accept a nonempty set of distinct zero-based axes in any order.
  For [2,3,2], reducing [0,2] or [2,0] yields [3] or [1,3,1] with
  `KeepDims`. Retain unselected axes in input order. Reducing every
  axis gives a scalar or all ones. Traverse each group in original
  row-major order so axis-list order cannot change rounding.
- Use the product of selected extents as the observation count N.
  Preserve the [2.27 numerical rules](spec-2.27.md#numerical-behavior)
  for compensation, scaled moments, finite inputs and overflow. Compute
  spread about the common mean. Apply N or N − 1 once per group.
- Reject uninitialized inputs, scalar inputs, empty lists, duplicates
  and invalid axes with `ENDArrayError`, even on empty arrays. Validate
  shape and byte counts on both word sizes. A retained zero extent
  means no groups. Otherwise zero observations yield zero for sum and
  an error for the other operations. Sample statistics require N ≥ 2.
- Preserve immutable ownership and detached exports. A one-axis list
  should agree with the existing call. Check FPC overload resolution
  and method references before choosing overloads or separate names.
  Keep all existing calls and declarations compatible.
- Defer extrema and index tuples, missing-value policies, weights,
  parallel kernels, mutable views and changes to `TIndexNDArray`.

## Feasibility decision

**Proceed to Phase 2.** The [private prototype](../benchmarks/MultiAxisPrototype.inc)
met the [Phase 1 checks](todo-2.29.md#phase-1-feasibility) in checked
and optimized Linux x86-64 builds. Across 4,374 cases the largest scaled
error against the rational reference was 2.214 × 10⁻¹⁶ (rounded).
The [measurements](../benchmarks/multi-axis-2.29.md#what-the-measurements-support)
show rank-dependent working storage. Reducing [16,8,8192] over [0,2]
used 288 extra heap bytes including the eight results. Permuting to
group the observations first used 8,388,928 bytes.

Use the existing numerical rules and one-axis path for adjacent axes.
For separated axes, preserve source order and carry compensation across
blocks. Keep the general coordinate traversal for irregular layouts.
Review short-block performance before integration. For [65536,8,2],
direct sample variance took 1.54 times the grouped median. Keep the
existing reshape recipe documented for adjacent axes and for consumers
that can reuse grouped data.

## Integrated API

[Example 65](../examples/65_channel_statistics.pas) uses axis lists
on the existing method names. The [contract](spec-2.29.md) retains
all previous declarations. A single-axis group starts directly at its
base offset. For irregular layouts the implementation computes each
additional block offset from its index. The [engineering results](../benchmarks/multi-axis-2.29.md#engineering-results)
compare timing and memory with existing calls.
See the [release checklist](todo-2.29.md).
