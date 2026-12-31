# Array reductions for 2.27.0 — Phase 1

**Recommendation.** Read one axis directly from immutable row-major
storage. Use compensated sums and a corrected two-pass calculation for
variance. Keep the reduced axis at length one when centering data for
broadcasting. The [worked example](../tasks/plan-2.27.md) shows why a
valid broadcast can silently subtract the wrong mean.

## Reproduction

Run from the repository root with Free Pascal 3.2.2 and NumPy 2.3.5.

```sh
python3 benchmarks/run_array_reduction_feasibility.py --mutations
```

The [driver](run_array_reduction_feasibility.py) builds the
[standalone probe](ArrayReductionFeasibility.lpr) in temporary directories.
It uses `-Cr -Co -Ci -Sa -gh -gl` for checked execution and `-O3` for
the optimized build. NumPy is a development dependency. Measurements
below use Linux x86-64 and the library from [v2.26.0](https://github.com/ikelaiah/mathlib-fp/tree/v2.26.0).
No public declarations changed.

## Shape and numerical checks

For a selected axis of length N, let S be the product of the extents
to its right. Flat output position j starts at
`(j div S) * N * S + (j mod S)`. Read N values S positions apart.
Retaining the axis changes the output shape only. Skip stride arithmetic
when there are no output positions. Removing the only zero extent can
expose an oversized result, even if the original array needed no data.

The driver checks every axis with and without retention for all shapes
of ranks one through four with extents 0 through 3. Additional shapes
cover rank five, rank 32 and a longer sample axis. The 2,584 cases use
[NumPy reductions](https://numpy.org/doc/stable/reference/routines.statistics.html)
on the same binary64 values. They check exact output shapes, sums,
extrema and the first zero-based indices of ties. Mean, variance and
standard deviation use a scaled error limit of 1e−12 with denominator
`max(1, abs(reference))`. Both population and sample divisors are checked.

The probe reports only a zero sum for an empty line and omits sample
statistics for a singleton. Empty output shapes have no lines. The
driver checks these distinctions and rejects a scalar axis, a negative
axis, an axis past the rank and an oversized output from reducing
[2147483647, 0, 2147483647] along axis one. Phase 2 must specify how
individual operations signal undefined results.

Seven additional fixtures use exact fractions of the input Doubles.
The driver rounds the exact variance to binary64 before taking its
square root. It also requires relative agreement within 1e−12 for these
fixtures, including the variance near 1e−200. Each build passed 66,848
value comparisons over 2,591 cases, plus the four rejections. Maximum
scaled error was 1.586e−16. Heap tracing reported zero unfreed blocks.

| Input and statistic | 2.26.0 StatsKit | Welford update | NumPy | Probe and exact reference |
| --- | ---: | ---: | ---: | ---: |
| [1e16, 1, −1e16] sum | 0 | — | 0 | 1 |
| [1e16, 1e16 + 2] sample variance | 4 | 4 | 4 | 2 |
| 4,097 readings near 1e12, sample variance | 1.169473762e−5 | 3.816821845e−6 | 3.816792741e−6 | 3.816791321e−6 |
| 1,001 copies of 0.1, sample variance | 2.005741252e−30 | 0 | 1.927855874e−34 | 0 |

Neumaier compensation recovers small terms lost during addition. For
variance, first estimate the mean. Then accumulate both the deviations
and their squares with compensation. If D is the sum of deviations and
Q the sum of squares, divide `Q − D * (D / N)` by N or N − 1.
In the second row the true mean lies between adjacent Doubles. Correcting
the residual removes the error from rounding that mean.

This prototype uses bounded finite fixtures. Squaring a deviation can
overflow or underflow. A production implementation needs an explicit
range policy and tests for nonfinite inputs, representable means with
overflowing sums and standard deviations whose variance cannot fit.

## Storage and timing

The input has shape [8, samples, 16] with values `(i mod 41) − 20`.
The export path uses the released `ToArray`, one reusable line buffer and
`TStatsKit.Mean`. Packing copies the chosen axis to the last position
before compensated summation. Direct methods use a prepared flat buffer
as a stand-in for access inside the array unit. These are estimates of
kernel cost. Input construction, shape planning and wrapping a result as
a public record are outside the measurements.

Median milliseconds per call on an AMD EPYC 9V74 Linux host follow.
Each method ran five batches of 12 calls, rotating the order. The driver
reports minima and maxima too. The three mean paths agreed exactly on
these small integers. The variance check used exact integer raw moments.

| Samples | Axis | Export mean | Pack mean | Direct mean | Direct population variance |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 1,024 | 1 | 1.423 | 1.278 | 0.669 | 1.503 |
| 8,192 | 0 | 11.391 | 11.971 | 4.439 | 14.619 |
| 8,192 | 1 | 14.291 | 15.403 | 7.500 | 12.366 |
| 8,192 | 2 | 9.359 | 11.164 | 4.626 | 11.871 |

The direct sample-axis mean at 8,192 samples ranged from 5.656 to
12.883 ms. Timings are host-specific. The stronger reason to use
strides is storage. For the 8 MiB input, the [allocation counter](BenchmarkAllocations.pas)
measured the following peak increases at allocation boundaries.

| Sample-axis method | Calls to allocator | Peak extra bytes |
| --- | ---: | ---: |
| Export and gather | 3 | 8,455,360 |
| Pack axis last | 2 | 8,389,760 |
| Direct mean | 1 | 1,088 |
| Direct variance | 1 | 1,088 |

Both direct methods needed 1,024 bytes for 128 output Doubles plus
64 bytes of allocator overhead at both sample counts. A public
implementation also needs shape storage proportional to rank.
Computing a reduction takes one or two passes over the values plus
work proportional to the result size and rank.

## Fault checks

The clean control passed. Each of six separate changes compiled and
produced the expected wrong statistic. The driver detected lost sum
compensation, the wrong sample divisor, a missing residual correction,
last-index ties for each extremum and a hard-coded unit stride.
Crashes, timeouts and unrelated failures fail the experiment. Repeat
on the integrated library and both Windows targets before release.

## Phase 2 public API checks

Run `python3 benchmarks/run_array_reduction_feasibility.py --library` to
compile the [public API probe](ArrayReductionProbe.lpr) in checked and
optimized modes. It calls the [array unit](../src/AlgebraLib.NDArrays.pas)
directly, verifies agreement of the result shapes and sends each value
and index to the same independent references used in Phase 1.

Both Linux x86-64 builds with FPC 3.2.2 and NumPy 2.3.5 passed 2,591
layouts, four rejections and 66,848 comparisons each. Maximum scaled
error was 1.586e−16. Heap tracing reported zero unfreed blocks. The
[unit tests](../tests/TestArrayReductions.pas) also cover rejected empty
and singleton lines, nonfinite values, index ownership, extreme ranges
and [trial centering](../examples/63_center_trials.pas).

The timings, storage measurements and isolated faults above refer to the
prototype. Repeat those checks on the public implementation in Phase 3.
