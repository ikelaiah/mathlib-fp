# Multi-axis statistics feasibility for 2.29.0

**Phase 1 recommendation.** Proceed to API design for six operations.
See the [engineering results](#engineering-results) for the released overloads.
The [trial workflow](../tasks/plan-2.29.md#reproduce-on-v2280) gives
population variance 45 for channel 0. Averaging trial variances gives 9.
Across the planned 8 MiB separated input, direct reduction took 288 extra
heap bytes including eight outputs. Grouping the values first took
8,388,928 bytes. Very short blocks still favor grouping for some statistics.

## Reproduce

Run from the repository root with FPC 3.2.2, Python 3.12.14 and NumPy 2.3.5.

```sh
python3 -B -u -W error benchmarks/check_multi_axis.py --mutations
```

The [driver](check_multi_axis.py) inserts the [prototype](MultiAxisPrototype.inc)
into a temporary copy of [AlgebraLib.NDArrays](../src/AlgebraLib.NDArrays.pas).
The [probe](MultiAxisFeasibility.lpr) runs checked (`-Cr -Co -Ci -Sa -gl -gh`)
and optimized (`-O3`) builds with `-B -FcUTF8`. Use `--skip-profile`
to run just the correctness checks and `--compiler PATH` to select FPC.
The selector in the temporary unit is private to this experiment.
The library and [2.28 API](../docs/reference/api/public-api-2.28.0.json)
were unchanged during Phase 1. NumPy is a development dependency.

## Traversal and arithmetic

Validate axes before checking the output size. Build the output shape
in input order and count groups with the existing byte-count guard.
If a retained dimension is zero, there are no groups. Otherwise divide
the input count by the group count to get N. This avoids multiplying
selected extents on an empty input. For example, reducing [0,2] on
[2,0,3] gives no groups. Reducing [0,1] gives three empty groups and
only sum can return a value for each.

One axis uses the existing reducer. Adjacent axes collapse into a
single axis via an immutable reshape. For separated axes, treat the
final consecutive run of selected dimensions as a strided block.
For [trial, channel, sample] over [0,2], each block covers one trial
at a fixed channel. When only the first selected dimension varies
outside this run, compute the block start with a constant stride.
For more complex layouts a coordinate cursor advances and rewinds
after each pass. The output cursor advances only along retained axes.
Sorting is unnecessary because the input dimensions determine traversal
order. Storage beyond the result grows with rank. Each block transition
can scan up to the rank in the worst case.

The magnitude pass rejects nonfinite values and determines the scale.
The sum and its compensation span every block in a group. For moments,
one more pass accumulates squared deviations and the residual around
the common mean. Correct for residual error before dividing by N or
N − 1. Take the square root before rescaling standard deviation.
See the [single-axis contract](../tasks/spec-2.27.md#numerical-behavior)
for the underlying assumptions.

## Accuracy and error handling

Linux x86-64 on AMD EPYC 9V74 produced the following results per build.

| Check | Result |
| --- | ---: |
| Ranks 1–4, extents 0–3, every nonempty subset | 4,340 cases |
| Total including larger shapes, workflow, stress and boundary inputs | 4,374 cases |
| Six operations with both dimension policies | 52,488 responses |
| Expected `ENDArrayError` responses | 13,578 |
| Returned values checked against coordinate groups | 73,364 |
| Values also checked against NumPy | 73,252 |
| Maximum scaled error against the rational reference | 2.214 × 10⁻¹⁶ |
| Maximum relative error on nonzero references | 2.214 × 10⁻¹⁶ |
| Maximum scaled error against NumPy | 4.190 × 10⁻¹⁶ |

The checked run had zero unfreed blocks. Each response also matched
the reversed axis list, or the released call for a single axis, with
identical shapes and binary64 words or the same rejection. Additional
layouts include ranks 5, 6 and 32, non-unit strides and unsorted lists.
Invalid inputs include scalar and uninitialized records, malformed axis
lists on populated and empty arrays, nonfinite values, and output sizes
that overflow after a zero extent is removed.

The reference groups input coordinates in a dictionary, sums exact
binary64 fractions and evaluates central moments about the exact mean.
It uses 80 decimal digits for square roots before conversion to Double.
NumPy independently checks ordinary inputs and the trial workflow with
explicit population and sample divisors. For no output groups the driver
checks only the empty shape via NumPy sum. Invalid observations and
extreme stress cases use the library contract and rational reference.

Require scaled error `abs(actual - reference) / max(1, abs(reference))`
at most 10⁻¹² and relative error at most 10⁻¹² for nonzero references.
Sums, exact zeros and the [trial fixture](../tasks/plan-2.29.md#reproduce-on-v2280)
must match exactly. The probe verified all 12 centered values. Stress
inputs exercise cancellation, large offsets, rounded means, tiny spreads
and overflowing or underflowing variances with representable deviations.
These tests cannot establish correct rounding for arbitrary input ranges.

## Fault sensitivity

The unmodified builds passed first. Both builds detected all five
isolated source changes through the intended comparison. A compilation
failure or runtime crash fails the experiment.

| Injected fault | Witness |
| --- | --- |
| Zero the outer selected stride | Channel 0 sum became 20 instead of 44 |
| Reverse retained dimensions | Mean shape changed from [2,3] to [3,2] |
| Average trial population variances | Channel 0 variance became 9 instead of 45 |
| Divide sample variance by N | Channel 0 variance became 45 instead of 60 |
| Discard the compensation term | Sum of [10¹⁶, 1, −10¹⁶, 0] became 0 instead of 1 |

## Storage and elapsed time

For T trials, C channels and S samples, use [T,C,S] over [0,2]
(separated) and [C,T,S] over [1,2] (adjacent). Both yield C groups.
Compare the prototype with the grouped 2.28 route. For separated axes,
that route permutes [1,0,2] and reshapes to [C,T×S]. Adjacent inputs
need only the reshape. Both then reduce axis 1. For mean, also chain
two one-axis means, starting with the innermost or outermost selected
axis. These groups have equal sizes. The chained approaches do not
compute the variance across all readings.

Each flat input value at index i is `((37*i) mod 251 - 123) / 8`.
The group sizes are powers of two, so chained means match exactly
on this fixture. Measure one operation with [heap instrumentation](BenchmarkAllocations.pas)
and check the output against the grouped path outside timing. Rotate
the order of methods across five batches. Each batch processes 1,048,576
values in eight calls for 1 MiB inputs and one call for 8 MiB inputs.
Exclude input preparation, reference generation and centering. Times
include the data rearrangement used by each method. These shared-host
measurements describe the tested layouts only.

### What the measurements support

- At rank three, increasing the input from 1 to 8 MiB with eight outputs
  changed neither direct peak nor allocation count. Increasing from eight
  to 64 outputs added exactly 448 bytes for 56 more Doubles. Direct
  overhead beyond output values stayed at 224 bytes in five allocations
  for separated axes and 256 bytes in eight allocations for adjacent axes.
  The driver checks for changes in overhead and call count within each
  layout. The probe also limits storage to the result plus 1,024 bytes
  and at most ten allocations at rank three.
- For [16,8,8192] over [0,2], direct population variance took 20.27 ms
  versus 24.67 ms for grouping. A direct mean took 11.82 ms versus
  12.04 ms for the faster chained mean. With 64 channels the inner-first
  mean was faster (14.11 versus 16.32 ms), and grouped population
  variance also had a lower median. The observed ranges overlap.
- For adjacent axes the prototype delegates to the same single-axis
  arithmetic as the reshape route. Explicit reshape used four fewer
  allocations and 128 fewer bytes. The largest adjacent slowdown was
  1.31× for sum on the eight-channel 8 MiB input. Phase 2 should keep
  this route simple and avoid copying shape metadata unnecessarily.
- As an extra stress test, divide 8 MiB into 65,536 trials with just two
  samples per channel. Moving between blocks occurs far more frequently.
  An initial cursor-only run took 63.31 ms for direct population variance.
  The fixed-stride shortcut in the tested prototype took 49.69 ms in a
  separate run. These runs have different host noise. The final grouped
  comparison was still faster at 44.49 ms. Sample variance took 1.54×
  the grouped time. Recheck this workload during integration. A caller
  reusing an already grouped buffer for many operations may also prefer
  the 2.28 approach. The prototype avoids silently taking an input-sized
  copy to improve a particular timing.

### Peak heap bytes and allocation calls

Each cell gives bytes / calls for one operation, including result storage.
For each layout, storage was constant across all six direct reductions
and across all six grouped reductions. The final two columns apply to mean only.
For separated inputs, inner first reduces samples before trials. Outer
first reduces trials before samples.

| Layout | T | C | S | Direct | Grouped | Inner first | Outer first |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| adjacent | 16 | 8 | 1024 | 320 / 8 | 192 / 4 | 1,280 / 6 | 65,792 / 6 |
| adjacent | 16 | 8 | 8192 | 320 / 8 | 192 / 4 | 1,280 / 6 | 524,544 / 6 |
| adjacent | 16 | 64 | 1024 | 768 / 8 | 640 / 4 | 8,896 / 6 | 524,992 / 6 |
| separated | 16 | 8 | 1024 | 288 / 5 | 1,048,896 / 9 | 1,280 / 6 | 65,792 / 6 |
| separated | 16 | 8 | 8192 | 288 / 5 | 8,388,928 / 9 | 1,280 / 6 | 524,544 / 6 |
| separated | 16 | 64 | 1024 | 736 / 5 | 8,389,376 / 9 | 8,896 / 6 | 524,992 / 6 |
| separated | 65536 | 8 | 2 | 288 / 5 | 8,388,928 / 9 | 4,194,560 / 6 | 352 / 6 |

### Timing batches

Median milliseconds per call, with the minimum and maximum in parentheses.
SD denotes standard deviation. Each layout lists T, C and S in that order.
The two chained means are shown only on the mean row.

| Layout (T, C, S) | Operation | Direct | Grouped | Inner first | Outer first |
| --- | --- | ---: | ---: | ---: | ---: |
| adjacent (16, 8, 1024) | Sum | 1.69 (1.63–1.86) | 1.71 (1.47–1.73) | — | — |
| adjacent (16, 8, 1024) | Mean | 1.59 (1.28–2.53) | 1.71 (1.58–2.70) | 1.94 (1.25–2.37) | 1.55 (1.48–2.66) |
| adjacent (16, 8, 1024) | Population variance | 3.91 (3.28–8.16) | 5.13 (2.92–7.10) | — | — |
| adjacent (16, 8, 1024) | Sample variance | 2.59 (2.29–3.62) | 2.65 (2.38–3.18) | — | — |
| adjacent (16, 8, 1024) | Population SD | 2.65 (2.10–3.43) | 2.59 (2.13–2.80) | — | — |
| adjacent (16, 8, 1024) | Sample SD | 2.28 (2.18–2.61) | 2.35 (2.14–2.90) | — | — |
| adjacent (16, 8, 8192) | Sum | 17.04 (14.34–18.58) | 12.97 (10.99–21.16) | — | — |
| adjacent (16, 8, 8192) | Mean | 12.68 (10.47–22.37) | 13.85 (10.38–17.23) | 13.19 (10.26–14.84) | 18.79 (16.91–25.61) |
| adjacent (16, 8, 8192) | Population variance | 19.80 (17.72–44.03) | 33.83 (16.77–62.54) | — | — |
| adjacent (16, 8, 8192) | Sample variance | 19.93 (17.11–26.84) | 18.56 (15.99–44.87) | — | — |
| adjacent (16, 8, 8192) | Population SD | 19.81 (16.04–21.05) | 21.29 (20.36–24.15) | — | — |
| adjacent (16, 8, 8192) | Sample SD | 20.23 (17.31–29.66) | 18.20 (16.40–20.80) | — | — |
| adjacent (16, 64, 1024) | Sum | 13.48 (11.11–36.17) | 14.63 (11.34–20.65) | — | — |
| adjacent (16, 64, 1024) | Mean | 12.42 (12.23–22.85) | 12.64 (8.90–15.04) | 24.11 (11.39–38.57) | 13.64 (13.00–37.80) |
| adjacent (16, 64, 1024) | Population variance | 18.76 (16.92–20.09) | 19.34 (16.10–32.88) | — | — |
| adjacent (16, 64, 1024) | Sample variance | 22.82 (19.49–23.66) | 24.25 (20.87–36.10) | — | — |
| adjacent (16, 64, 1024) | Population SD | 21.93 (18.53–85.88) | 23.61 (18.18–26.14) | — | — |
| adjacent (16, 64, 1024) | Sample SD | 18.46 (15.87–20.60) | 16.55 (15.94–16.87) | — | — |
| separated (16, 8, 1024) | Sum | 1.44 (1.27–1.54) | 2.09 (1.90–2.43) | — | — |
| separated (16, 8, 1024) | Mean | 1.50 (1.18–1.89) | 2.13 (1.98–2.97) | 1.81 (1.34–1.91) | 1.91 (1.79–6.15) |
| separated (16, 8, 1024) | Population variance | 2.90 (2.51–3.96) | 3.71 (3.01–3.97) | — | — |
| separated (16, 8, 1024) | Sample variance | 2.66 (2.24–3.68) | 4.10 (3.40–7.12) | — | — |
| separated (16, 8, 1024) | Population SD | 4.44 (2.78–13.53) | 4.02 (3.19–4.64) | — | — |
| separated (16, 8, 1024) | Sample SD | 2.07 (1.95–3.43) | 2.52 (2.27–3.57) | — | — |
| separated (16, 8, 8192) | Sum | 11.03 (9.93–15.41) | 18.73 (15.13–41.67) | — | — |
| separated (16, 8, 8192) | Mean | 11.82 (11.49–15.82) | 17.99 (16.19–20.92) | 12.04 (10.23–13.64) | 17.90 (12.25–20.37) |
| separated (16, 8, 8192) | Population variance | 20.27 (16.80–22.31) | 24.67 (18.41–25.69) | — | — |
| separated (16, 8, 8192) | Sample variance | 23.60 (19.10–25.41) | 28.62 (21.13–34.99) | — | — |
| separated (16, 8, 8192) | Population SD | 20.08 (18.11–21.63) | 24.12 (21.16–24.80) | — | — |
| separated (16, 8, 8192) | Sample SD | 23.35 (18.78–43.47) | 29.72 (25.45–48.50) | — | — |
| separated (16, 64, 1024) | Sum | 15.02 (11.48–17.22) | 22.11 (19.58–27.06) | — | — |
| separated (16, 64, 1024) | Mean | 16.32 (13.52–79.85) | 20.41 (19.37–30.91) | 14.11 (12.47–18.06) | 16.39 (14.22–17.35) |
| separated (16, 64, 1024) | Population variance | 34.65 (24.77–39.25) | 31.89 (30.14–40.23) | — | — |
| separated (16, 64, 1024) | Sample variance | 26.99 (23.46–39.20) | 36.88 (30.99–53.71) | — | — |
| separated (16, 64, 1024) | Population SD | 25.47 (23.55–56.11) | 31.56 (25.72–36.25) | — | — |
| separated (16, 64, 1024) | Sample SD | 26.82 (21.82–38.78) | 36.12 (29.18–41.77) | — | — |
| separated (65536, 8, 2) | Sum | 21.15 (19.87–42.85) | 31.58 (25.47–45.65) | — | — |
| separated (65536, 8, 2) | Mean | 25.48 (20.84–34.26) | 30.45 (26.24–54.31) | 27.21 (23.56–34.26) | 28.22 (15.19–37.60) |
| separated (65536, 8, 2) | Population variance | 49.69 (45.19–73.12) | 44.49 (35.11–77.84) | — | — |
| separated (65536, 8, 2) | Sample variance | 52.52 (43.82–88.35) | 34.01 (28.35–40.63) | — | — |
| separated (65536, 8, 2) | Population SD | 53.99 (48.13–77.52) | 38.41 (36.26–41.05) | — | — |
| separated (65536, 8, 2) | Sample SD | 45.08 (36.59–75.24) | 39.85 (33.24–44.60) | — | — |

## Engineering results

Run these from the root of the 2.29.0 tree. The first command builds the
probe directly against the public overloads. The second runs the public
test suite against isolated source faults. Run the third command from
each release tree to compare the original one-axis calls.

```sh
python3 benchmarks/check_multi_axis.py --library
python3 tools/check_multi_axis_mutations.py
python3 benchmarks/run_array_reduction_feasibility.py --library
```

The [implementation](../src/AlgebraLib.NDArrays.pas) now shares one
arithmetic kernel across both calling conventions. It encodes retained
and outer selected axes as extents and strides, with the fastest dimension
first. Irregular block offsets come from mixed-radix index arithmetic.
There is no mutable cursor to rewind. Adjacent axes share the single
line kernel directly, saving four allocations against the prototype
in the Linux rank-three test.

Both Linux builds reproduced the Phase 1 case counts and error maxima
through the public overloads. The [nine targeted faults](../tools/check_multi_axis_mutations.py)
include both trial averaging and an incorrect sample divisor. All nine
were caught, as were the 12 legacy one-axis faults. The earlier
[one-axis driver](run_array_reduction_feasibility.py) reported the
same 66,848 checked values per build and maximum scaled error
1.586 × 10⁻¹⁶ for 2.28.0 and 2.29.0.

### Linux measurement details

The public operation used 288 peak extra bytes in five allocations
for [16,8,8192] over [0,2], including 64 bytes for results. Permuting
and reshaping then reducing one axis used 8,388,928 bytes in nine
allocations. For [16,64,1024], only the result payload grew, by 448
bytes. For adjacent axes with eight outputs the peak fell from 320
bytes in the prototype to 224 bytes. These allocation observations depend on the
compiler, allocator and platform.

### Existing one-axis calls

The first integrated implementation calculated a block offset even
for one line. After seeing slower one-axis timings we changed the
shared kernel to consume the first line directly. The table compares
2.28.0, the initial implementation and the revised one on [8,8192,16].
It reports median process CPU milliseconds per call on Linux, in a
separate run from the wall-clock tables.

| Axis | Method | 2.28.0 | Initial | Revised |
| ---: | --- | ---: | ---: | ---: |
| 0 | Mean | 14.98 | 18.51 | 16.59 |
| 0 | Population variance | 27.39 | 29.76 | 25.63 |
| 1 | Mean | 14.27 | 15.05 | 13.98 |
| 1 | Population variance | 20.84 | 21.64 | 20.67 |
| 2 | Mean | 15.11 | 15.66 | 15.14 |
| 2 | Population variance | 20.90 | 29.30 | 21.48 |

For this diagnostic run use the [one-axis benchmark](ArrayReductionFeasibility.lpr)
with `-O3`, Linux `CLOCK_PROCESS_CPUTIME_ID` and only `PublicMean`
and `PublicVariance`. Run one pass of six calls per axis per process.
Rotate the three builds over nine rounds. The revised median improved
over the initial implementation on all six comparisons, though the
axis-zero mean remained about 11% slower than 2.28.0. The ranges
overlapped (13.11–22.90 ms in 2.28.0 and 13.84–22.99 ms in 2.29.0).
All measured one-axis results still used two allocations. This test
does not establish a general speedup.

On [65536,8,2] over [0,2], the public sample variance took a median
40.25 ms compared with 38.22 ms for grouping. Short blocks remain
worth measuring for applications that can afford the extra copy.

### Public API on three targets

The [Windows job](https://github.com/ikelaiah/mathlib-fp/actions/runs/52966459042)
used Lazarus 4.8 and FPC 3.2.2 on the hosted Windows runner.
Both Windows targets passed the same checked and optimized references,
storage checks, targeted faults and clean package consumers. These tables
use five rotated batches per method. Times are median milliseconds per
operation with the minimum and maximum in parentheses. Peak heap and
allocation calls were measured separately. Compare methods within a row.

| Target | Shape [trial, channel, sample] | Statistic | Direct bytes / calls | Grouped bytes / calls | Direct ms | Grouped ms |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| Linux | [16,8,1024] | Mean | 288 / 5 | 1,048,896 / 9 | 1.83 (1.27–2.04) | 2.52 (1.81–3.11) |
| Linux | [16,8,1024] | Population variance | 288 / 5 | 1,048,896 / 9 | 2.80 (2.40–8.15) | 4.00 (3.39–5.54) |
| Linux | [16,8,8192] | Mean | 288 / 5 | 8,388,928 / 9 | 13.99 (12.12–18.34) | 20.50 (18.77–27.23) |
| Linux | [16,8,8192] | Population variance | 288 / 5 | 8,388,928 / 9 | 20.17 (19.80–21.39) | 25.29 (21.33–36.85) |
| Linux | [16,64,1024] | Mean | 736 / 5 | 8,389,376 / 9 | 12.48 (11.62–14.66) | 24.15 (17.08–36.09) |
| Linux | [16,64,1024] | Population variance | 736 / 5 | 8,389,376 / 9 | 32.38 (20.98–35.37) | 37.05 (31.16–46.86) |
| Linux | [65536,8,2] | Mean | 288 / 5 | 8,388,928 / 9 | 20.53 (17.00–21.53) | 25.85 (24.93–38.85) |
| Linux | [65536,8,2] | Population variance | 288 / 5 | 8,388,928 / 9 | 33.33 (30.76–35.42) | 34.50 (33.08–39.19) |
| WIN64 | [16,8,1024] | Mean | 288 / 5 | 1,048,896 / 9 | 1.02 (1.01–1.02) | 1.26 (1.25–1.26) |
| WIN64 | [16,8,1024] | Population variance | 288 / 5 | 1,048,896 / 9 | 1.52 (1.50–1.58) | 1.84 (1.77–2.08) |
| WIN64 | [16,8,8192] | Mean | 288 / 5 | 8,388,928 / 9 | 8.16 (8.16–9.02) | 9.84 (9.78–10.10) |
| WIN64 | [16,8,8192] | Population variance | 288 / 5 | 8,388,928 / 9 | 11.86 (11.84–11.93) | 13.59 (13.53–13.62) |
| WIN64 | [16,64,1024] | Mean | 736 / 5 | 8,389,376 / 9 | 8.08 (8.07–8.20) | 9.92 (9.91–9.98) |
| WIN64 | [16,64,1024] | Population variance | 736 / 5 | 8,389,376 / 9 | 12.12 (12.06–12.15) | 14.07 (14.04–14.15) |
| WIN64 | [65536,8,2] | Mean | 288 / 5 | 8,388,928 / 9 | 8.92 (8.89–9.04) | 11.45 (11.29–11.87) |
| WIN64 | [65536,8,2] | Population variance | 288 / 5 | 8,388,928 / 9 | 12.68 (12.67–12.74) | 15.20 (15.09–15.25) |
| WIN32 | [16,8,1024] | Mean | 176 / 5 | 1,048,768 / 9 | 3.67 (3.66–3.70) | 3.92 (3.92–3.92) |
| WIN32 | [16,8,1024] | Population variance | 176 / 5 | 1,048,768 / 9 | 6.16 (6.15–6.17) | 6.42 (6.40–6.55) |
| WIN32 | [16,8,8192] | Mean | 176 / 5 | 8,388,800 / 9 | 29.27 (29.23–29.31) | 31.19 (31.10–31.33) |
| WIN32 | [16,8,8192] | Population variance | 176 / 5 | 8,388,800 / 9 | 49.14 (49.02–49.47) | 51.06 (50.96–51.27) |
| WIN32 | [16,64,1024] | Mean | 624 / 5 | 8,389,248 / 9 | 29.33 (29.32–29.52) | 31.62 (31.33–31.66) |
| WIN32 | [16,64,1024] | Population variance | 624 / 5 | 8,389,248 / 9 | 49.40 (49.35–50.15) | 51.76 (51.50–51.84) |
| WIN32 | [65536,8,2] | Mean | 176 / 5 | 8,388,800 / 9 | 33.87 (33.78–33.92) | 33.58 (33.53–33.62) |
| WIN32 | [65536,8,2] | Population variance | 176 / 5 | 8,388,800 / 9 | 53.70 (53.70–53.91) | 53.46 (53.34–54.61) |

Both checked Windows suites reported zero unfreed blocks. The maximum
scaled error against the rational reference was 2.214 × 10⁻¹⁶ on Win64
and 2.212 × 10⁻¹⁶ on Win32. The maximum scaled difference from NumPy
was 4.190 × 10⁻¹⁶ on both. All three targets agreed on the trial
workflow, output shapes and rejection cases.
