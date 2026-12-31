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

## Phase 2 implementation

The [feasibility study](../benchmarks/array-reductions-2.27.md) supports
direct traversal, compensated sums and corrected two-pass variance.
The [development contract](spec-2.27.md) takes one zero-based axis and
a `KeepDims` option. [Example 63](../examples/63_center_trials.pas)
centers the readings and reports a peak sample index.

`TIndexNDArray` carries the reduced shape with `SizeInt` coordinates.
Population and sample statistics have explicit names to avoid ambiguity
with the [existing helpers](../src/StatsLib.Stats.pas). The matrix and
statistics APIs remain unchanged. Axis tuples and general permutations
are deferred. Packing the selected axis into contiguous lines used an
extra full input buffer in the prototype.

## Phase 3 engineering evidence

The [integrated measurements](../benchmarks/array-reductions-2.27.md#phase-3-engineering-evidence)
showed that reducing the sample axis retained 128 results as the input
grew from 1 MiB to 8 MiB. Peak heap held steady on each target. Export
and gather was faster for the mean on these inputs. The case for direct
traversal is storage, shape safety and numerical behavior.

Linux x86-64, Win64 and Win32 passed the reference, regression and fault
checks. Both Windows targets also ran Example 63 through a Lazarus package
link. See the [candidate notes](../docs/releases/2.27.0/release-notes.md) and
[release checklist](todo-2.27.md). The published API and downloads remain at 2.26.0.
