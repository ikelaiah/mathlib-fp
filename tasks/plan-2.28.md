# 2.28.0 plan — Reorder sensor array axes

**Scope.** Provide one explicit axis permutation on immutable
`TDoubleNDArray` values. A recorder supplies [channel, sample, trial]
data. A downstream consumer expects [trial, sample, channel] so that it
can select a trial as a samples × channels matrix. The change is
additive. [Version 2.27.0](../docs/releases/2.27.0/release-notes.md)
is the comparison baseline.

## Where layout matters

The [library comparison](../docs/guides/topics/comparison.md#choosing-for-a-sensor-workflow)
describes both layouts. Calibration already works in the source layout
by shaping offsets and gains as [channels, 1, 1]. A mean over axis 1
already gives [channel, trial]. Read `ValueAt([0,1])` for channel 0 of
trial 1. Neither task needs a full reorder.

The gap appears when handing all trials to code written for
[Example 62](../examples/62_array_calibration.pas) and
[Example 63](../examples/63_center_trials.pas). The last axis varies
fastest. `Reshape` preserves flat order, so it can accept the desired
shape and silently change which readings belong to a trial.

### Reproduce on v2.27.0

1. Read Example 62 in [channel, sample, trial] order with shape [3,2,2]
   and flat values `[11,17,14,20, 22,28,25,31, 33,39,36,42]`.
2. Subtract `[10,20,30]` and multiply by `[2,1,0.5]`, both shaped [3,1,1].
   Call the resulting array A.
3. Compare `A.Reshape([2,2,3])` with a buffer filled in trial, sample,
   channel order from `A.ValueAt([channel,sample,trial])`. Wrap the
   buffer with `FromValues([2,2,3], Buffer)`.
4. For each result B, inspect `B.Mean(1).ValueAt([1,0])` and the first
   column of `B.Slice(0,1,1).Reshape([2,3]).ToMatrix`.

| Trial 1, channel 0 | First sample | Second sample | Mean |
| --- | ---: | ---: | ---: |
| Reshape alone | 5 | 4.5 | 4.75 |
| Explicit coordinate copy | 14 | 20 | 17 |

Both checked and optimized builds on Linux x86-64 with FPC 3.2.2
reproduced these values. The coordinate copy matched all 12 calibrated
readings, the centered first reading −3 and peak sample index 1.
This is a baseline experiment using the released API.

## Design to evaluate

Use one complete ordering of zero-based axes. The provisional call
`A.PermuteAxes([2,0,1])` means output axis i comes from input axis
`Order[i]`. For input shape [2,3,4], the output shape is [4,2,3] and
`B[k,i,j] = A[i,j,k]` in coordinate notation. The inverse order is
[1,2,0]. The recorder example uses [2,1,0], which is its own inverse
and cannot alone detect a reversed convention.

- Produce a contiguous row-major result. Compare a direct copy with
  repeated adjacent swaps. Preserve every Double bit pattern, including
  signed zero and NaN payloads. A layout operation needs no arithmetic.
- Keep [immutable ownership](spec-2.26.md). Identity may share read-only
  storage. Exports remain detached and prior aliases remain valid after
  reassignment. Decide how singleton-only moves share data in Phase 2.
- Reject invalid records, missing, extra, duplicate, negative and out-of-range
  axes with `ENDArrayError` before allocating result elements. Validate
  empty inputs too. A scalar takes the empty order. Return an empty
  result with its permuted shape before computing strides for zero extents.
- Leave matrix transpose, `Reshape`, broadcasting, reductions and
  `TIndexNDArray` unchanged. Defer writable or strided views, in-place
  mutation, extra transpose shortcuts and multi-axis statistics.

## Decision after feasibility

Prefer a single result allocation for values plus O(rank) working storage.
A public gather already solves the problem with explicit loops and a
second copy into `FromValues`. A strided view would change assumptions
throughout the [array unit](../src/AlgebraLib.NDArrays.pas).
The [2.27 measurements](../benchmarks/array-reductions-2.27.md#phase-3-engineering-evidence)
also give no reason to reorder an array automatically for one reduction.

The [feasibility results](../benchmarks/axis-permutation-2.28.md) met
the mapping and storage requirements. Proceed with the [direct copy](spec-2.28.md).
The 8 MiB reversal needed half the peak extra storage of repeated swaps.
For just one trial, filling the matrix directly used about 512 KiB.
For means alone, retain the source layout. [Example 64](../examples/64_reorder_trials.pas)
shows the full handoff.
