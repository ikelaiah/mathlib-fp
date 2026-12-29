# Rational resampling feasibility for 2.23.0

[Phase 2 integration results](#phase-2-integration-results) cover the
public API. The original study below covers the test-only prototype.

**Phase 1 decision.** Proceed to API review. The numerical, continuity, failure
and storage criteria passed on Linux x86-64, Win64 and Win32. The
results support a single opt-in converter for the proposed scope.

This study tests the [proposed contract](../tasks/spec-2.23.md) on
[2.22.0](https://github.com/ikelaiah/mathlib-fp/tree/v2.22.0).
The [prototype](ResamplingPrototype.pas) and [test driver](ResamplingFeasibility.lpr)
live under benchmarks. They add no library dependency or public declaration.

## Reproduction

From the repository root with FPC 3.2.2 and Python 3, run

```sh
python3 tools/test_resampling_reference.py
python3 benchmarks/run_resampling_feasibility.py --mutations
```

On Windows use `python` and pass `--compiler` with the full path to each
target's fpc.exe. Omit `--mutations` for the Win32 arithmetic and functional
run. The [runner](run_resampling_feasibility.py) rebuilds with
`-B -FcUTF8` and either `-Ci -Cr -Co -Ct -Sa -gh -gl` or `-O3`.
It stores fixtures, logs and binaries in
`build-temp/resampling223/<cpu>-<os>/`. A failed compilation, crash or
timeout cannot substitute for the expected fault-specific assertion.

## Independent reference

The [generator](../tools/generate_resampling_reference.py) evaluates the
centered sinc and symmetric Hamming window using 48-digit decimal
arithmetic, quadrant reduction and a sine series. It inserts zeros, sums
the entire convolution in input order and then takes every Qth sample
from index zero. It rounds to binary64 for export. It shares neither
coefficient code nor phase indexing with the Pascal program. The
[analytical tests](../tools/test_resampling_reference.py) check quadrant
values, symmetry, unit sum, sinc zeros, identity, empty input, impulse
placement, factor reduction and counts.

Two independent generations must give identical bytes and SHA-256
`416d8024c8faf5fe248622a7d2c3c2657a14c9d25ee862bc0256c9e06b62cf85`.
The 60 cases contain 22,662 outputs including tails. They cover impulses
at each of seven input positions, empty and singleton inputs, identity,
integer and rational rates, 6/9 and 1024/1536 reduction, 147/160 and
160/147, and the factor limit in both directions.

## Filter and timing

The released FIR already supports the required design. With a 97-tap
Hamming filter, 259 samples in uneven blocks followed by 96 zeros matched
one continuous streaming call exactly. The [first Win32 check](https://github.com/ikelaiah/mathlib-fp/actions/runs/52507898047)
also required bitwise parity between two separate library kernels,
`ApplyFIRFilter` and `TStreamingFIR`. They round the product and addition
at different points. Use the existing [FIR test](../tests/TestAppliedNumerics.pas)
tolerance of 1e-15 for this comparison. Keep exact chunk invariance for
both the original stream and the proposed resampler.

The table gives the magnitude of the
centered frequency response at a 96 kHz intermediate rate, before gain
scaling. The imaginary residual stayed below 1e-12.

| Frequency (kHz) | 10 | 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18 | 19 | 20 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Gain | 0.999510 | 1.002218 | 1.002776 | 0.923323 | 0.500319 | 0.078123 | 0.002140 | 0.000767 | 0.001118 | 0.001084 | 0.000983 |

The first Linux build missed the tap tolerance by using a lower-precision
intermediate in the cutoff expression. The maximum error was 9.71e-9.
Forcing Double division in `7 / Double(16 * R)` fixed the discrepancy
without relaxing the error budget. Keep this check in the integrated tests.

| 48 → 32 kHz measurement | [2.22 interpolation](../tasks/plan-2.23.md#what-happens-with-2220) | Linux prototype | Acceptance |
| --- | ---: | ---: | --- |
| 1 kHz amplitude | 0.99892946 | 1.00208854 | Within 0.005 of 1 |
| 12 kHz amplitude | 0.85355339 | 1.00277585 | Within 0.005 of 1 |
| 20 kHz folded to 12 kHz | 0.62940952 | 0.00098272 | At most 0.002 |
| Steady DC deviation | — | 0.00025982 | At most 0.001 |

Each tone used 4,801 samples and the interior projection in the plan.
The alias was about −60.15 dB relative to the unit input at this one
frequency. The transition table shows why that number cannot serve as a
stopband guarantee. The impulse peaks at output 16, a 0.5 ms delay. At
5/3 the delay is 80/3 output periods. An impulse at input 2 centers on
output 30 without rounding the delay.

## Continuity, limits and failures

The next output is a bounded offset in 0 through Q − 1 from the start
of the next block. Each complete group of Q inputs produces P outputs.
Only the remaining input count is multiplied by P before rounding.
The final tail covers T − P additional intermediate ticks, adjusted for
the pending offset. For the 2/3 split at 2,402 samples the prototype
emits 1,602 and 1,599 samples and flushes 32. All 3,233 outputs match
the batch result. A separate call on each block would lose the phase.

Across 11 ratios, the driver checks every partition of lengths 1 through
8 with empty blocks inserted, then one seeded 4,801-sample partition per
ratio. This gives 2,816 exact comparisons on each execution profile.
Tests also cover repeated flush, use after close, reset, copied state,
independent output, uninitialized use, invalid ratios, a reduced factor
of 513, nonfinite data, arithmetic overflow and retry. The stream computes
the output and replacement history before committing the new phase.
An additional identity test found that summing from positive zero erased
the sign of negative zero. After validating the input, a reduced 1/1 now
copies it directly. The test checks the bits and verifies independent
storage.

The byte ceiling is `High(SizeInt) div 8` samples. Checks use length
previews only near this ceiling. They cover identity, expansion up to
512/1 with and without the tail, 1/512 and 511/512 where the naive
intermediate product would overflow. The ceiling checks representability.
Actual available memory can be smaller.

## Storage and measurement method

The largest numeric state at 1/512 is 16,385 taps plus 16,384 history
values, or 262,152 bytes. At 2/3 it is 97 taps plus 48 prior inputs, or
1,160 bytes. The [measurement program](ResamplingMeasurements.inc) uses
192 input samples per block, emitting 128 plus a single 32-sample flush.
It releases each output before the next call. It measures live heap
relative to the pre-construction baseline and checks it again after
processing. Peak figures are cumulative FPC heap high-water marks above
that baseline at setup, after processing and after flush. They include
temporary arrays. The process uses no expanded input buffer.

Timings are medians of three fresh optimized processes, using
CLOCK_MONOTONIC on Linux and QueryPerformanceCounter on Windows. Setup is
nanoseconds per construction. Processing and flush are nanoseconds per
output in the corresponding stage. Allocation hooks are active during each
measurement. Individual construction and flush timings are particularly
sensitive to scheduling. Use these results for feasibility only.

## Platform results

These checks used FPC 3.2.2. The [Windows run](https://github.com/ikelaiah/mathlib-fp/actions/runs/52508744144)
used the same test files as the Linux run. Maximum errors below come from
the optimized builds. DC and symmetry cover all 511 non-unity filter
lengths. Tap and output comparisons use the decimal fixtures.

| Platform | Sample error | Tap error | DC sum error | Symmetry error | Unfreed blocks |
| --- | ---: | ---: | ---: | ---: | ---: |
| Linux x86-64 | 2.44e-15 | 8e-17 | 1.58e-14 | 4.34e-19 | 0 |
| [Win64](https://github.com/ikelaiah/mathlib-fp/actions/runs/52508744144/job/162448802613) | 2.89e-15 | 1.7e-16 | 1.53e-14 | 1.39e-17 | 0 |
| [Win32](https://github.com/ikelaiah/mathlib-fp/actions/runs/52508744144/job/162448802068) | 2.44e-15 | 6e-17 | 1.53e-14 | 4.34e-19 | 0 |

Win32 reported a maximum difference of 2.22e-16 between the existing
FIR kernels. Its byte-count ceiling was 268,435,455 Doubles. The 64-bit
ceiling was 1,152,921,504,606,846,975. Both are arithmetic checks only.

| Platform | Blocks | Live bytes | Peak bytes setup / processing / flush | Setup ns | Processing ns/output | Flush ns/output |
| --- | ---: | ---: | --- | ---: | ---: | ---: |
| Local Linux x86-64 | 100 | 1,248 | 1,664 / 2,752 / 2,752 | 21,633 | 348.9 | 924.5 |
| Local Linux x86-64 | 10,000 | 1,248 | 1,664 / 2,752 / 2,752 | 21,823 | 565.9 | 4,101.5 |
| Win64 | 100 | 1,248 | 1,664 / 2,752 / 2,752 | 21,000 | 75.4 | 375.0 |
| Win64 | 10,000 | 1,248 | 1,664 / 2,752 / 2,752 | 22,300 | 76.9 | 793.8 |
| Win32 | 100 | 1,200 | 1,600 / 2,656 / 2,656 | 17,300 | 674.2 | 775.0 |
| Win32 | 10,000 | 1,200 | 1,600 / 2,656 / 2,656 | 17,900 | 675.2 | 1,456.3 |

At 2/3, construction took three allocation calls, processing took two per
block (output and replacement history), and flush took one. The 100-fold
increase in input length left live and peak heap unchanged. The Linux
host reported an AMD EPYC 9V74. The Windows jobs used separate hosted
runners. These samples do not establish a speed ratio between platforms.

## Decision and remaining work

The checked and optimized controls passed on all three targets. Every
target matched the reported tone amplitudes and DC ripple to ten decimal
places. Linux and Win64 each detected eight isolated prototype faults
covering cutoff units, gain, phase, per-block rounding, lost history,
missing tail, repeated flush and premature commit. Win32 ran the
functional, storage and arithmetic tests. The existing 1,142 library
tests passed separately on Linux, along with the API decision and
documentation checks.

Keep the existing FIR designer, 512 reduced-factor limit and causal
output grid for API review. Document the delay and tail explicitly.
The prototype copies history for transactional updates and record
isolation. At 1/512 a small block may copy 16,384 history values even
when it emits no sample. Measure this case before making throughput
claims or choosing the final internal layout. Repeat the fault checks
on integrated code and qualify clean archives before release.

## Phase 2 integration results

The [public API](../tasks/spec-2.23.md#public-api) uses a circular
history and one evaluation loop for streaming and batch output. The
[FPCUnit suite](../tests/TestPolyphaseResampling.pas) adds 12 tests,
including exact sample comparisons for 1,275 short partitions, ring
wraparound, copied streams, rollback on a failed flush, near-limit counts
and regression checks for both interpolation helpers.

| FPC 3.2.2 target | Full suite | Checked heap | Largest absolute output error |
| --- | --- | --- | ---: |
| Linux x86-64 | 1,154 passed in normal, optimized and checked builds | Zero unfreed blocks in full suite | 2.44e-15 |
| [Win64](https://github.com/ikelaiah/mathlib-fp/actions/runs/52511832885/job/162459253609) | 1,154 passed with -O3 | Zero unfreed blocks in focused tests, reference and both examples | 2.89e-15 |
| [Win32](https://github.com/ikelaiah/mathlib-fp/actions/runs/52511832885/job/162459254154) | 1,154 passed with -O3 | Zero unfreed blocks in focused tests, reference and both examples | 2.44e-15 |

The [reference check](ResamplingReferenceCheck.lpr) compared all 22,662
outputs against the original 60 decimal fixtures. Uneven blocks plus
flush matched batch output on each build. Examples 24 and 59 ran on
all three targets. Linux also passed all 60 examples and 41 output
contracts. The isolated snapshot preview added eight declarations and
retained all 3,418 prior identities and classifications.

### History updates at 1/512

The [history comparison](ResamplingHistory.lpr) processes 5,000 calls
per row, starting from a fresh stream and repeating the same block.
The original prototype copies 16,384 previous samples per block. The
integrated implementation updates only the retained suffix and detaches
shared storage before writing. The table shows allocation calls and
median elapsed milliseconds for five Linux x86-64 processes with FPC
3.2.2 and -O3. Construction and flush are outside the counters.

| Samples per call | Outputs | Prototype calls | API calls | Prototype ms | API ms |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 10 | 5,010 | 10 | 127 | 5 |
| 16 | 157 | 5,157 | 157 | 145 | 75 |
| 192 | 1,875 | 6,875 | 1,875 | 485 | 1,050 |

The integrated loop eliminated one allocation per block with an unshared
stream. At 192 samples per call the integrated path took longer despite
the reduction in allocations. This comparison includes both ring indexing
and the DSP unit's checked arithmetic helpers. Profile those costs
separately in Phase 3 before drawing throughput conclusions.

### Reproduce the public checks

```sh
out=build-temp/resampling-api
mkdir -p "$out"
python3 tools/generate_resampling_reference.py "$out/reference.txt"
fpc -B -O3 -FcUTF8 -Fusrc -FU"$out" -FE"$out" benchmarks/ResamplingReferenceCheck.lpr
"$out/ResamplingReferenceCheck" "$out/reference.txt"
fpc -B -O3 -FcUTF8 -Fusrc -Fubenchmarks -FU"$out" -FE"$out" benchmarks/ResamplingHistory.lpr
for run in 1 2 3 4 5; do "$out/ResamplingHistory"; done
```

## Phase 3 integrated measurements

Run `python3 benchmarks/run_resampling_evidence.py` with FPC 3.2.2.
The runner uses -O3 and the same fixture digest as Phase 1. It checks
the public converter against the independent reference and compares
50 complete 4,801-input conversions with explicit zero insertion,
full FIR convolution and decimation. Both paths include design and
the entire tail. Timing is descriptive and varies with host load.

### History cost

On Linux x86-64, the median 192-sample case across three processes
took 1,351 ms with both checked helpers. Isolating the inner loop in
temporary builds gave 458 ms with product checks alone, 688 ms
with addition checks alone and 193 ms with neither. These diagnostic
builds used only bounded cosine inputs. The production loop now
uses direct arithmetic when the operand bounds guarantee a product
at most 1e300 in magnitude and a sum at most 2e300. Other operands
still take the checked path. Repeat with the history harness above.

The revised converter took 445 ms against 471 ms for the prototype
(medians of three fresh runs). Individual runs overlapped. The revised
loop retained the 1,875 versus 6,875 allocation counts. These data do
not establish a general speed advantage.

### Response and storage

For the 48 to 32 kHz projection, the Linux output amplitudes at 1,
10, 11, 12, 13, 14 and 15 kHz were 1.002089, 0.999510, 1.002218,
1.002776, 0.923323, 0.500319 and 0.078123. The aliases for 17, 18,
19 and 20 kHz measured 0.000767, 0.001118, 0.001084 and 0.000983.
Maximum interior DC error was 0.000260. The sweep omits the degenerate
16 kHz sine projection at output Nyquist.

For each stream, the numeric state holds 97 taps and 48 history values
(1,160 bytes). Each call processes 192 inputs and releases 128 outputs.
Peak heap is cumulative above the pre-setup baseline. Time is the median
of three processes in ns for setup, then ns per output for processing
and flush. Each flush returns 32 samples.

| Platform | Blocks | Retained bytes | Peak bytes | Allocation calls | Median ns |
| --- | ---: | ---: | --- | --- | --- |
| Local Linux x86-64 | 100 | 1,248 | 1664/2336/2336 | 3/100/1 | 77817/1074/2093 |
| Local Linux x86-64 | 10,000 | 1,248 | 1664/2336/2336 | 3/10000/1 | 28352/848/1577 |
| Hosted Linux x86-64 | 100 | 1,248 | 1664/2336/2336 | 3/100/1 | 17783/159/422 |
| Hosted Linux x86-64 | 10,000 | 1,248 | 1664/2336/2336 | 3/10000/1 | 18737/158/760 |
| Hosted Win64 | 100 | 1,248 | 1664/2336/2336 | 3/100/1 | 27100/130/622 |
| Hosted Win64 | 10,000 | 1,248 | 1664/2336/2336 | 3/10000/1 | 31500/133/894 |

The [candidate audit](https://github.com/ikelaiah/mathlib-fp/actions/runs/52605800060)
reported direct and polyphase times of 575.1 and 155.4 ns per output on
hosted Linux, and 962.2 and 129.5 ns on Win64. Both comparisons had zero
maximum difference. The local Linux direct and polyphase batches agreed exactly at 1,620 and
696 ns per output respectively. The [paired Windows run](https://github.com/ikelaiah/mathlib-fp/actions/runs/52601823944)
uses the same program. The release qualification bundles retain the
measurements in `logs/resampling-evidence.log`.

### FFT advisory

The longer comparison repeats the original 65,536-point input in six
pairs of 64 warmed calls each. It alternates which path runs first and
checks the bin-one magnitude difference against 2e-8. The Linux clock
counts nanoseconds. The Windows program reports the performance counter
frequency. The existing five-call performance contract and its advisory
threshold remain in force.

On Win64 the 10 MHz timer counted 100 ns ticks. Across 384 calls per
path, the copy and in-place baseline averaged 3.175 ms per call and
the allocating transform averaged 4.528 ms. The mean paired ratio was
1.43 and the largest was 1.46. Hosted Linux averaged 3.660 and 4.542 ms
respectively, with a mean paired ratio of 1.24. The earlier 2.13 Windows
ratio did not recur in this longer comparison. Neither FFT path changed.
