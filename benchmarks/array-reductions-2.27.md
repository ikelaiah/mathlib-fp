# Array reductions for 2.27.0

**Recommendation.** Read one axis directly from immutable row-major
storage. Use compensated sums and a corrected two-pass calculation for
variance. Keep the reduced axis at length one when centering data for
broadcasting. The [worked example](../tasks/plan-2.27.md) shows why a
valid broadcast can silently subtract the wrong mean.

## Phase 1 reproduction

Run from the repository root with Free Pascal 3.2.2 and NumPy 2.3.5.

```sh
python3 benchmarks/run_array_reduction_feasibility.py --mutations
```

The [driver](run_array_reduction_feasibility.py) builds the
[standalone probe](ArrayReductionFeasibility.lpr) in temporary directories.
It uses `-Cr -Co -Ci -Sa -gh -gl` for checked execution and `-O3` for
the optimized build. NumPy is a development dependency. Measurements
in Phase 1 used Linux x86-64 and the library from [v2.26.0](https://github.com/ikelaiah/mathlib-fp/tree/v2.26.0).
Phase 1 changed no public declarations.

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
[2147483647, 0, 2147483647] along axis one. The [public contract](../tasks/spec-2.27.md)
specifies how individual operations signal undefined results.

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
Crashes, timeouts and unrelated failures fail the experiment. See the
[integrated checks](#phase-3-engineering-evidence) for the public methods.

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

## Phase 3 engineering evidence

On Linux x86-64, Win64 and Win32, the integrated sample-axis mean
kept peak extra heap below 1.2 KiB for an 8 MiB input. Export and
gather ran faster on all three targets. The public methods add
finite-input checks, compensated arithmetic and shaped results.

The [Windows development run](https://github.com/ikelaiah/mathlib-fp/actions/runs/52911259147)
tested the same source as Linux, commit `059dc0c`. Each target used
FPC 3.2.2 and NumPy 2.3.5. Both checked and optimized builds on every
target passed 2,591 layouts, four rejections and 66,848 comparisons
per build. Each reported a maximum scaled error of 1.586e−16. The seven
exact fixtures are included in those totals.

To repeat the checks, run the following from the repository root.
Use `--compiler` with either command to select an FPC executable.

```sh
python3 benchmarks/run_array_reduction_feasibility.py --library
python3 tools/check_array_reduction_mutations.py
```

The [benchmark](ArrayReductionFeasibility.lpr) uses the same
[8, samples, 16] inputs and rotating batches as Phase 1. It times complete
calls to `Mean`, `PopulationVariance` and `ArgMax` with `KeepDims=True`,
including shape calculation and result construction. The export workaround
has a precomputed layout and returns a flat buffer. Input construction,
allocation tracking and validation are outside the timed intervals.
The harness checks every mean against export and gather, every variance
against integer moments and every index against a first-maximum scan.

### Peak storage and timing

The allocation check runs separately for each method, with the input
already built. It requires two allocations for the public call and a
peak live heap increase between the payload size and that size plus
512 bytes. The allowance covers shape storage and allocator overhead
for these rank-three inputs. The benchmark measures FPC heap usage at
allocation boundaries. It excludes any later export or subtraction.

Peak extra heap in bytes for axis 1 follows. Each public method made
two allocations. Export and gather made three. Win32 uses four-byte
`SizeInt` indices.

| Target | Samples | Export mean | Mean or population variance | ArgMax |
| --- | ---: | ---: | ---: | ---: |
| Linux x86-64 | 1,024 | 1,057,984 | 1,152 | 1,152 |
| Linux x86-64 | 8,192 | 8,455,360 | 1,152 | 1,152 |
| Win64 | 1,024 | 1,057,984 | 1,152 | 1,152 |
| Win64 | 8,192 | 8,455,360 | 1,152 | 1,152 |
| Win32 | 1,024 | 1,057,888 | 1,088 | 560 |
| Win32 | 8,192 | 8,455,264 | 1,088 | 560 |

For 8,192 samples, reducing axis 0 produces 131,072 results, axis 1
produces 128 and axis 2 produces 65,536. On Linux x86-64 all three public
methods used exactly 128 bytes beyond the payload on each axis.
The mean and variance make a magnitude and finiteness pass before
compensated summation. Variance makes a further pass for deviations.
The export workaround uses the simpler `TStatsKit.Mean`.

Median milliseconds per call follow. Each row uses five batches of
12 calls per method with rotating order. Timing is advisory. Compare
columns within a row, since runner hardware and load vary.

| Target | Samples | Axis | Export mean | Mean | Population variance | ArgMax |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Linux x86-64 | 1,024 | 1 | 1.784 | 2.040 | 2.945 | 1.093 |
| Linux x86-64 | 8,192 | 0 | 12.305 | 16.982 | 24.692 | 10.507 |
| Linux x86-64 | 8,192 | 1 | 14.870 | 17.874 | 20.735 | 10.285 |
| Linux x86-64 | 8,192 | 2 | 10.595 | 14.382 | 21.312 | 8.036 |
| Win64 | 1,024 | 1 | 0.325 | 0.703 | 1.098 | 0.435 |
| Win64 | 8,192 | 0 | 2.485 | 6.332 | 11.196 | 3.226 |
| Win64 | 8,192 | 1 | 2.824 | 6.013 | 9.072 | 3.447 |
| Win64 | 8,192 | 2 | 2.018 | 6.590 | 10.614 | 3.609 |
| Win32 | 1,024 | 1 | 0.943 | 2.765 | 4.633 | 0.859 |
| Win32 | 8,192 | 0 | 7.841 | 27.803 | 48.479 | 6.971 |
| Win32 | 8,192 | 1 | 7.447 | 22.392 | 37.147 | 6.941 |
| Win32 | 8,192 | 2 | 6.910 | 24.443 | 42.293 | 7.075 |

On the Linux AMD EPYC 9V74 host, the public sample-axis mean at
8,192 samples took 16.025–22.001 ms per call across batches. Its
median was about 20% slower than export and gather. The corresponding
Win64 and Win32 medians were 2.13 and 3.01 times the export time.
The storage advantage held at both sample counts. The timing comparison
covers only these inputs and these two Pascal approaches.

### Fault detection

The [fault driver](../tools/check_array_reduction_mutations.py) compiles
a clean control and 12 independent changes to the array unit. Each change
must trigger a single assertion failure in its designated test. A compiler
error, runtime exception or unrelated failure invalidates the run.

| Area | Injected faults |
| --- | --- |
| Layout and ownership | Drop the retained axis, assume unit stride, return shared index storage |
| Extrema | Return the last minimum or last maximum on ties |
| Statistics | Lose compensation, omit the residual correction, divide sample variance by N, skip the square root, omit scaling for tiny values |
| Validation | Accept an empty mean, overlook infinity after the first value of an extrema scan |

The original nonfinite fixture mixed infinities and NaN. A later NaN
could still trigger the expected rejection when a check missed infinity.
The revised test isolates each invalid value. The release runner includes
the 12 checks from 2.27.0 onward. NumPy and timing comparisons remain
separate from archive qualification.

All three targets passed the clean control and caught all 12 faults.

### Regression and package checks

- Each target passed all 1,197 FPCUnit tests under `-O3` and
  `-Cr -Co -Ci -Sa -gl -gh`. Checked suites and reference probes
  reported zero unfreed heap blocks.
- Linux x86-64 and Win64 ran all 64 examples and verified 45 output
  contracts. On Win64 and Win32, separate clean Lazarus 4.8 profiles
  registered `mathlib_fp.lpk` with `--add-package-link`. An external
  project requiring that package compiled [Example 63](../examples/63_center_trials.pas)
  without a direct source search path. Both executables matched all
  five output lines, including the centered reading −3 and peak index 1.
- Two independent API previews produced identical files for 57 units and
  3,479 declarations. The array unit added 16 declarations. All 3,463
  existing declarations retained their 2.26.0 entries.
