# Vector feasibility for 2.31

## Question

Can a reusable Double vector calibrate a channel and report log power faster
without changing which error a caller sees or overwriting output on failure?
This [study](../tasks/spec-2.31.md) starts from [2.30](vector-2.30.md).
Phase 1 used benchmark-only prototypes. The measurements below describe
that experiment before integration.

## Decision

Advance the **resumed scan** to API design. Keep the current library
implementation until the integrated path repeats these checks. The measured
speedup exceeds the proposed 1.2× threshold at both large sizes on both
64-bit hosts. Replacing validation alone does not remove the cost of the
logarithm. The full report improved by 1.24–1.39× on those sizes.

| Host | Elements | Separate | Combined | Resumed | Combined, late subnormal | Resumed, late subnormal | Full report |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Linux x86-64 | 1,024 | 3.37× | 4.19× | 4.06× | 0.83× | 4.19× | 1.38× |
| Linux x86-64 | 65,536 | 3.50× | 4.37× | 4.30× | 0.85× | 4.11× | 1.39× |
| Linux x86-64 | 1,048,576 | 3.30× | 3.71× | 3.52× | 0.84× | 3.24× | 1.35× |
| Win64 | 1,024 | 3.42× | 4.11× | 4.08× | 0.84× | 4.05× | 1.23× |
| Win64 | 65,536 | 3.43× | 4.07× | 4.07× | 0.84× | 4.12× | 1.24× |
| Win64 | 1,048,576 | 3.41× | 4.08× | 4.04× | 0.85× | 4.09× | 1.25× |

The calibration columns use the released `AxpyInto` as control on matching
data. The report compares reusable paths on ordinary inputs. Restarting
both scans after encountering the last subnormal repeated almost all the
validation work. We rejected that approach after reproducing the regression
in three processes. Resuming from the first exceptional pair eliminated it.
An early exceptional pair can still require almost the entire RTL scan.
Subnormal gains, early exceptions and other distributions need separate
timings before generalizing.

At 1,048,576 elements, each allocating report used two allocations and
16,777,344 extra peak heap bytes. The prepared report and all four prepared
transforms used zero allocations. Median times in ns per element follow.
These are medians of process medians, so dividing the displayed values
can differ from the paired speedups above.

| Host | Unchecked scalar report | Allocating report | Reusable report | Resumed report |
| --- | ---: | ---: | ---: | ---: |
| Linux x86-64 | 28.748 | 55.745 | 42.544 | 29.708 |
| Win64 | 28.373 | 44.114 | 40.918 | 32.786 |

See the [Linux samples](vector-linux-2.31.json),
[Win64 samples](vector-win64-2.31.json) and [Win32 checks](vector-win32-2.31.json).
The [Windows experiment](https://github.com/ikelaiah/mathlib-fp/actions/runs/53107355103)
ran on the same Pascal and Python sources as the local study.
The [artifact audit](https://github.com/ikelaiah/mathlib-fp/actions/runs/53108198950)
verified its SHA-256 digest and recomputed the sample medians. The reports
group fresh processes under `ordinary` and `late`. Each method records six
samples in ns per element, their median, allocation calls and peak bytes.

## Reproduce

For the original Phase 1 study, use commit `682b8fb`. From Phase 2 onward
the same commands exercise the integrated public transforms. The `current`
control reproduces the two RTL scans from 2.30, and `resumed` calls the
library's real `AxpyInto` directly. Both reusable reports call the public
`LnInto`. The [Phase 2 contract](../tasks/spec-2.31.md) records the new
measurements separately.

Use FPC 3.2.2 on Linux x86-64 or Windows x86 with SSE support. The reference
driver uses Python and mpmath 1.3.0. Run from the repository root.

```sh
python3 benchmarks/vector_study.py --checks-only
python3 benchmarks/vector_study.py > ordinary.json
python3 benchmarks/vector_study.py --late-subnormal > late.json
```

Use `--compiler PATH` for a specific FPC installation. The [driver](vector_study.py)
builds in a temporary directory with `-B -FcUTF8 -O3`, first adding
`-Cr -Co -Sa -gl` for a checked run. Both profiles must pass before timing.
Run Win32 with `--checks-only`. Each timed run starts three fresh processes.
Machine details, fixture hash, accuracy and individual samples are in the
linked reports. The hosts are shared. Clocks and affinity were uncontrolled.

## What was tested

- [Validation](VectorValidation.lpr) constructs binary64 inputs directly.
  For each sign and all 2,048 exponents it tries five fractions, including
  zeros, subnormals, both infinities, quiet and signaling NaNs. It compares
  the RTL pair, a raw exponent test and a guarded test under the default
  mask, all exceptions masked, invalid unmasked and denormal unmasked.
  A masked zero divided by zero checks that the harness reads and clears
  sticky flags. The probe checks the mask, x87 and MXCSR flags on return
  and the exception class on a trap. This is a sample of fractions.
- [Calibration](VectorPrototype.pas) compares `TVectorKit.AxpyInto` with two
  separate scans and a single paired scan. Both restart the original call
  for exceptional inputs. A third version resumes RTL validation from the
  first exceptional pair, finishing X before Y. Its skipped prefixes contain
  only normal numbers and zeros. Length mismatches and exceptional gains
  still take the original path. All checks precede resizing and writes.
- [Contract checks](VectorChecks.lpr) cover lengths 0, 1, 3, 1,023, 1,024,
  65,536 and 1,048,576. They compare bytes, allocation counts, shared
  storage, exact aliases, resizing, late invalid inputs, multiple faults
  and the original exception class and message. Unary checks compare both
  storage forms, including in-place use, and require unchanged output on
  rejected values. A zero power is a caller decision. For example, flag
  the affected channel as missing before requesting a log report. The
  prototype rejects zero instead of silently choosing a positive floor.
- The [timing program](VectorStudy.lpr) uses one worker. For zero-based
  index `i`, X is `((i mod 1024) + 1) / 512` and Y is
  `((i mod 257) + 1) / 128`. Calibration computes `1.5 X + Y`. The report
  then takes the natural log. The allocating and reusable controls use
  the same prototype log with current calibration. The fast report uses
  resumed calibration. The scalar loop assumes valid inputs, so it cannot
  establish an equivalent checked speedup. The stress run replaces only
  the last Y with the smallest positive subnormal.
- The timer uses CLOCK_MONOTONIC or QueryPerformanceCounter. After warmup,
  double repetitions to at least 1/12 second, then take six batches in
  alternating order. Check all outputs after each batch. Use the median
  of three within-process ratios of batch medians (control time divided
  by candidate time). Above one means faster. Allocation calls and extra
  peak heap bytes come from a separate warmed call. These measurements
  compare Pascal implementations on the same host. They do not measure
  MtxVec, general SIMD performance or every possible input distribution.

## Accuracy and naming

The independent 90-digit grid uses 2,304 sine, 2,946 exponential, 307
logarithm and 309 square-root inputs. Require error divided by
`max(1, abs(reference))` at most 2e-12. For nonzero normal references
below 1e-12 in magnitude also require relative error at most 2e-12.
For subnormals and zero use at most one minimum spacing. Check the sign
of zero for sine and square root. Exercise the two sides of exponential
overflow and underflow, including rounding to zero.

Both checked and optimized profiles matched the original classification,
flags and exception behavior for all 20,480 inputs per mask on Linux x86-64,
Win64 and Win32. Neither implementation trapped on this grid. The prototypes
passed all 5,866 numerical cases per profile on each target. Worst scaled
error was below 1.75e-16. A separate Linux heap trace found zero unfreed
blocks in the contract checks.

On Linux and Win32, direct `System.Sin` missed the tiny-result relative bound in 318
cases near multiples of π. Win64 passed the same grid directly.
The prototype subtracts the nearest multiple
of π in four pieces, then corrects the sign. It rejects magnitudes over
65,536 radians. This sampled range assumes ordinary round-to-nearest.
It is not a proof for all arguments or rounding modes.

A compile experiment added the eight proposed signatures with stub bodies
to a temporary copy of `TVectorKit`. Both `Norm2` overloads then resolved
`Sqrt(SumSquares)` to the vector method. Explicit `System.Sqrt` in those
two places restored compilation and all 1,225 existing Linux tests passed.
This checks name resolution in the current suite. External callers using
`with` still need review before adopting these names.
