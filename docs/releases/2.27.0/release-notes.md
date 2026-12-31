# mathlib-fp 2.27.0 release candidate

## Center readings within a trial

After [calibrating each channel](../../../examples/62_array_calibration.pas),
subtract the mean over samples with `A.Subtract(A.Mean(1, True))`.
Keeping the sample axis at length one aligns the means with the
correct trials. [Example 63](../../../examples/63_center_trials.pas)
also reports a population standard deviation and a peak sample index.

## Public API

The [array guide](../../guides/domains/algebra.md#reduce-one-array-axis)
covers ten methods on `TDoubleNDArray`. Reduce one zero-based axis with
`Sum`, `Mean`, `Min`, `Max`, `ArgMin`, `ArgMax` or the named population
and sample variance and standard deviation methods. The two index
queries return immutable `TIndexNDArray` values and select the first
occurrence on ties.

Inputs must be finite. Empty lines have sum zero. Sample statistics
require two observations, and all remaining operations require one.
The [contract](../../../tasks/spec-2.27.md) describes empty outputs,
range errors and copying rules. Existing matrix and statistics methods
remain unchanged. The [API reference](../../reference/api/reference-2.27.0.md)
retains every 2.26.0 declaration and adds 16 in `AlgebraLib.NDArrays`.

## Costs and availability

The [measurements](../../../benchmarks/array-reductions-2.27.md#phase-3-engineering-evidence)
show steady memory use for a fixed output size. The compensated sample-axis
mean took longer than exporting and gathering on all three tested targets.
See the [library comparison](../../guides/topics/comparison.md#choosing-for-a-sensor-workflow)
and [qualification record](qualification.md).

Try the candidate on `release/2.27.0`. The published stable release is 2.26.0.
