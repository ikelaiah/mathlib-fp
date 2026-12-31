# 2.27.0 single-axis reduction contract

`AlgebraLib.NDArrays` extends `TDoubleNDArray`. Each operation takes
`(Axis: SizeInt; KeepDims: Boolean = False)` and leaves the input
unchanged. The axis must exist and be zero-based. A scalar has no axis.
Negative axes, tuples of axes and implicit flattening are outside this API.

| Method | Result for one line along the axis | Minimum length |
| --- | --- | ---: |
| `Sum` | Compensated sum, zero for an empty line | 0 |
| `Mean` | Arithmetic mean | 1 |
| `Min`, `Max` | First occurrence of the extreme value | 1 |
| `ArgMin`, `ArgMax` | First zero-based position of the extreme along the axis | 1 |
| `PopulationVariance`, `PopulationStandardDeviation` | Divide the centered sum of squares by N | 1 |
| `SampleVariance`, `SampleStandardDeviation` | Divide by N − 1 | 2 |

Standard deviations take the square root after division. A singleton
has zero population variance and standard deviation. The names make
the denominator explicit alongside the existing `TStatsKit` conventions.

## Shape and ownership

Remove the chosen axis by default. With `KeepDims = True` replace its
extent by one. Preserve all other extents and their order. A vector
therefore produces a scalar [] or a vector [1]. The final axis varies
fastest. An output with any zero extent contains no lines to evaluate,
so all methods return empty results in that case. For [2,0,3], reducing
axis zero yields [0,3]. Reducing axis one produces six empty lines,
so only `Sum` succeeds.

All value results are immutable `TDoubleNDArray` records. Index methods
return immutable `TIndexNDArray` records with the same shape rules.
`Rank` and `ElementCount` return `SizeInt`. `ValueAt(Indices)` takes one
zero-based coordinate per output axis and returns a `SizeInt`. Use
`ValueAt([])` on a scalar. `Shape` and `ToArray` return detached
`TSizeIntArray` copies. Assignment can share read-only storage.

Invalid axes, uninitialized records, invalid coordinates, insufficient
observations, nonfinite inputs and unrepresentable output sizes raise
`ENDArrayError`. Removing a zero axis requires a new size check even
when the input used no value storage. Allocations remain subject to
available memory.

## Numerical behavior

- Each line is scanned in increasing coordinate order. Strict comparisons
  preserve the first index on ties. Every value must be finite, including
  values after an extremum.
- Sum and mean use Neumaier compensation. For very large inputs, a
  power-of-two scale keeps the running total in range. Divide before
  undoing that scale for the mean.
- After checking the magnitude, compute the scaled mean and then
  accumulate deviations and their squares with compensation. Subtract
  the squared residual divided by N to correct for the rounded mean.
  Clamp a negative roundoff residue to zero. Power-of-two scaling
  protects the squares of very large or very small deviations.
- Undo the scale twice for variance and once after the square root for
  standard deviation. An overflowing result raises `ENDArrayError`.
  A representable mean or standard deviation can succeed independently
  of the corresponding sum or variance. Ordinary Double rounding and
  underflow apply. These algorithms do not guarantee exact rounding
  under arbitrary cancellation or extreme differences in magnitude.

For rank R, input length M and output length K, the implementation takes
O(R + M + K) time and O(R) additional storage beyond the result. It
walks strided lines directly without exporting the array, permuting axes
or allocating per-line buffers.

See the [feasibility study](../benchmarks/array-reductions-2.27.md),
[unit tests](../tests/TestArrayReductions.pas) and
[centering example](../examples/63_center_trials.pas).
