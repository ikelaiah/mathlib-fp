# 2.29.0 multi-axis statistics contract

## Calling convention

[AlgebraLib.NDArrays](../src/AlgebraLib.NDArrays.pas) adds six overloads to
`TDoubleNDArray`. Each accepts `(const Axes: array of SizeInt; KeepDims: Boolean = False)`
and returns a `TDoubleNDArray`. The caller specifies a nonempty set of
distinct zero-based axes. The order of entries has no effect.

| Operation | Statistic over one group of N values | Minimum N |
| --- | --- | ---: |
| `Sum` | Compensated total | 0 |
| `Mean` | Total divided by N | 1 |
| `PopulationVariance` | Corrected centered sum of squares divided by N | 1 |
| `SampleVariance` | Same numerator divided by N − 1 | 2 |
| `PopulationStandardDeviation` | Square root of the population variance | 1 |
| `SampleStandardDeviation` | Square root of the sample variance | 2 |

The scalar-axis declarations come first and remain unchanged.
`A.Mean(1)` and `A.Mean([1])` share the original single-axis route.
FPC 3.2.2 accepted both typed and `TMethod` references to the original
method in a client compiled before and after adding the overloads.
[Compatibility tests](../tests/TestMultiAxis.pas) exercise this choice.
No index-array or extremum overloads are included.

## Shape, ownership and errors

Preserve the order of the retained dimensions. Remove selected dimensions
unless `KeepDims` is true, in which case set each selected extent to one.
Reducing every axis returns a scalar or a shape of ones. Results are
immutable. Assignment can share read-only values. Exports are detached.
The source and aliases survive reassignment.

Validate the full list before checking the output count. Reject
uninitialized arrays, scalar sources, empty lists, negative, duplicate
or out-of-range axes with `ENDArrayError`. A retained zero gives no
groups. With groups but no observations, only sum succeeds, returning
zero in each position. A sample statistic requires two observations
per group. Apply the [array size limits](spec-2.26.md) to the output
even when the source is empty. No stride multiplication is needed on
empty inputs. Available memory limits allocations.

## Traversal and accuracy

For [trial, channel, sample] reduced over [0,2], each group is all
readings of one channel. Compute N from the validated input count
divided by the group count. When nonempty, index each group and its
blocks in source row-major order. Consecutive selected dimensions form
a strided line. For separated runs, derive the next block from its
index and source strides. A single varying outer axis uses a constant
block stride. Singleton dimensions need no coordinate digits.

One set of accumulators spans every block. Reuse the [2.27 arithmetic](spec-2.27.md#numerical-behavior)
for scaled sums, corrected central moments and final rescaling.
Reject nonfinite observations, insufficient counts and overflowing
results with `ENDArrayError`. Mean and standard deviation can succeed
when sum and variance overflow. Ordinary underflow and rounding apply.
The [accuracy study](../benchmarks/multi-axis-2.29.md) covers stress
fixtures and describes the limits of the evidence.

For rank R, M observations and K groups, working storage is O(R)
beyond the output. The worst-case time bound is O(R × (1 + M + K)).
Arithmetic remains serial and needs no input-sized temporary or
allocation per group. See [Example 65](../examples/65_channel_statistics.pas).
