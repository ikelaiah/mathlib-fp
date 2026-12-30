# Streaming DSP checkpoint feasibility for 2.24.0

Start with [Phase 3 engineering evidence](#phase-3-engineering-evidence)
for the integrated library. The original study below records the results
for the isolated prototype.

**Phase 1 decision.** Proceed to API review for both stages. Restarts
matched uninterrupted processing bit for bit on the same build. The
largest scaled error across targets was 1.234e−15. Checkpoint size and
measured heap stayed constant as recording duration increased 100-fold.

The [2.23.0 restart experiment](../tasks/plan-2.24.md#restart-baseline-on-2230)
showed that a recorder can return the correct number of samples and
still corrupt the signal. This study tests whether it can stop between
blocks, exit and continue from the first unread input. It uses synthetic
samples and [2.23.0 sources](https://github.com/ikelaiah/mathlib-fp/tree/v2.23.0).

## Representation under test

The prototype at commit `755cdd9` staged temporary copies of
`EngineeringLib.DSP` and `InterchangeLib.Models` and added two private
includes. All processing, tap design and framing used the released code.
The [encoding](../tasks/spec-2.24.md#encoding) was adopted in Phase 2.

- Trial kind 7 saves each SOS section's five coefficients and both delays
  in processing order. Reconstruction uses the strict constructor and
  `RestoreState`.
- Trial kind 8 saves a recipe revision, lifecycle, reduced ratio, offset
  and detached input history in oldest-first order. The reader regenerates
  taps using the 2.23.0 recipe and sets the next write index to zero.
  It needs neither the previous ring index nor an input counter.
- A nonunity converter that has processed zeros can still owe a tail.
  The lifecycle distinguishes it from a fresh converter. A closed
  converter discards history values and phase but stays closed until
  reset. Open unity has no history or pending tail and encodes as fresh.

## Restart experiment

[The driver](checkpoints/run.py) runs [the probe](checkpoints/CheckpointProbe.lpr)
in three processes. An uninterrupted control produces all reference
vectors. A writer saves the filter and converter consecutively after
processing just the prefix. After the writer exits, the reader receives
only the checkpoint and suffix. It re-encodes the state byte for byte
before processing. The driver compares prefix and suffix outputs with
their respective slices of the control, separating filtered samples,
pre-flush outputs, tail and delay. It checks output counts and delay
against the rate equations.

Python independently evaluates both delay elements of each section via
the [transposed direct-form II recurrence](https://docs.scipy.org/doc/scipy/reference/generated/scipy.signal.sosfilt.html).
The expected converter bytes use the last H filtered inputs with left
zero padding, and offset `(-K × P) mod Q` after K inputs. This tests
checkpoint fidelity. The uninterrupted control uses the same DSP kernels.

The 12 process cases include three cuts of a 4,801-input signal, an
empty prefix and an empty suffix. Ratios include 1/1, 6/9, 2/3, 3/2,
147/160, 160/147, 1/512 and 512/1. At 1/512 the split at 16,403 inputs
wraps the longest history. Separate in-process tests cover every cut of
lengths 0 through 8 across all eight ratios (360 cases), every reduced
phase, signed zero, seeded uneven blocks, repeated saves, independent
copies, rejected input, empty blocks, flush, closed calls and reset.

### Negative controls

Resetting just one loaded stage reproduced the original discrepancy
on optimized Linux x86-64. Errors below are peak absolute differences
over all 3,233 samples, with no alignment or trimming.

| Inputs before exit | Reset converter, open + tail | Reset converter error | Reset SOS error |
| ---: | ---: | ---: | ---: |
| 2,400 | 3,201 + 32 | 1.16212743 | 0.30390899 |
| 2,401 | 3,201 + 32 | 1.16816674 | 0.17900466 |
| 2,402 | 3,202 + 31 | 1.16972627 | 0.27320885 |

Restoring both stages gave 3,201 pre-flush outputs and 32 tail samples
at every cut. The 2,402-input prefix produced 1,602 outputs. At 2,400
the phase is aligned, yet losing the converter history still changes
the signal.

## Format and compatibility

[The Python encoder](checkpoints/fixtures.py) uses little-endian
`struct` fields and `zlib.crc32`. The mixed stream starts with
[archived fixtures](../tests/PredictionLegacyFixtures.inc) for kinds
1–4, independently encoded GLM and PLS models for kinds 5–6 and two
copies of the proposed pair. Reads return at most three bytes at once.
The two pairs exercise exact element caps and `High(QWord)`.
The stream must round-trip exactly, including negative zero.

The 649 rejection cases include every truncation of both standard
objects, wrong loaders, damaged headers and checksums, invalid fields
with correct checksums, nonfinite values, unstable sections,
noncanonical states and impossible lengths. Counting reads checks that
zero caps fail before reading and oversized declarations stop at the
header. Invalid saves leave an empty destination. A checksum detects
corruption only. Checkpoints can contain recent input samples.

A separate Linux check against unmodified 2.23.0 units round-tripped
the first 449 bytes (kinds 1–6) and rejected each trial kind through
the spline loader. The 33 existing tests in `TestSOSIIR`,
`TestPolyphaseResampling` and `TestPredictionPersistence` passed in
checked Linux builds against both original and staged units, with
zero unfreed blocks.

## Hosted results

[Run 52646584492](https://github.com/ikelaiah/mathlib-fp/actions/runs/52646584492)
on 2026-12-30 tested the six probe files at
`477f1856fd847c72efc6918aa745fcf2b33ee375` against the tagged sources.
The temporary workflow ran [Linux x86-64](https://github.com/ikelaiah/mathlib-fp/actions/runs/52646584492/job/162921250399),
[both Windows targets](https://github.com/ikelaiah/mathlib-fp/actions/runs/52646584492/job/162921706096)
and [Linux reading Windows files](https://github.com/ikelaiah/mathlib-fp/actions/runs/52646584492/job/162925725428).
All three jobs passed with FPC 3.2.2.

On each target, the optimized and checked builds reproduced all 12 local
controls bit for bit. All six builds passed the split, lifecycle, mixed
fixture and rejection tests. Checked processes reported zero unfreed
blocks. The optimized builds exchanged data files in all six directions,
12 cases each. Counts, delay and re-encoded checkpoint bytes matched
exactly. Each reader also checked the repeated flush.

Each cell below is the largest `abs(actual − reference) / max(1, abs(reference))`
over the reader's suffix or tail relative to the **producer's** uninterrupted
output, rounded to four significant figures. The proposed limit is 1e−11.

| Writer → reader | Filtered | Before flush | Tail |
| --- | ---: | ---: | ---: |
| Linux → Win64 | 0 | 1.051e−15 | 8.295e−16 |
| Linux → Win32 | 1.110e−16 | 8.810e−16 | 8.267e−16 |
| Win64 → Linux | 0 | 1.051e−15 | 7.772e−16 |
| Win64 → Win32 | 1.110e−16 | 1.028e−15 | 8.723e−16 |
| Win32 → Linux | 2.220e−16 | 8.621e−16 | 8.267e−16 |
| Win32 → Win64 | 2.220e−16 | 1.234e−15 | 1.007e−15 |

## Storage and heap

Each row covers both 100 and 10,000 blocks of 192 samples, measured in
fresh optimized processes. All three byte counts were identical at both
durations. The pair includes a 144-byte two-section SOS object. The
converter occupies 58 + 8H bytes, where H is 48 or 16,384 here.

| Target | Ratio | Pair on disk | Live before save | Peak through load |
| --- | ---: | ---: | ---: | ---: |
| Linux x86-64 and Win64 | 2/3 | 586 | 3,040 | 9,888 |
| Win32 | 2/3 | 586 | 2,912 | 9,600 |
| Linux x86-64 and Win64 | 1/512 | 131,274 | 264,064 | 1,055,168 |
| Win32 | 1/512 | 131,274 | 263,920 | 1,054,800 |

The heap figures subtract `GetFPCHeapStatus.CurrHeapUsed` just before
filter construction. Peak uses the process high-water mark after loading
both objects and before flushing. It includes processing, originals,
stream storage, temporary buffers and restored models. It does not isolate
the incremental cost of either adapter. The element cap bounds serialized
values per object. Allow additional memory for regenerated taps, copies
and buffers.

## API review recommendations

Keep both adapters. Preserve the 2.23.0 recipe as revision 1 and require
a new revision if the design changes. A typed, detached state plus a
validated factory suffices for the converter. Keep the ring index and
taps private. Preserve the envelope limits before allocation and the
strict SOS stability check. Applications still need to track the input
cursor and commit matching output and checkpoint files.

Require exact replay within a fixed build and floating-point environment.
Retain the 1e−11 scaled gate for the bounded exchange fixtures. These
measurements do not establish cross-version reproducibility or a bound
for arbitrary signals and sections near the stability threshold.

## Phase 2 integration

The [driver](checkpoints/run.py) now compiles the public library directly.
The [unit tests](../tests/TestDSPCheckpoints.pas) include independent
[fixed bytes](../tests/DSPCheckpointFixtures.inc), nonseekable reads,
error propagation, limits, detached history and exact continuation.
[Example 60](../examples/60_streaming_dsp_checkpoints.pas) runs without
arguments or in separate processes via the example output checker.

Linux x86-64 with FPC 3.2.2 reproduced all 12 controls in optimized
and checked builds, passed 360 split cases and rejected all 649 malformed
inputs in each build. The integrated reader also reproduced the optimized
Linux prototype files exactly. The example joined 1,602 prefix and
1,631 suffix samples (including 32 on flush) with zero bit differences.

The optimized reader copies history into the new ring's existing storage.
Using the [same heap measurement](#storage-and-heap) at 1/512, the
integrated build peaked at 924,032 bytes for both durations, down from
1,055,168 in the prototype. At 2/3 the peak remained 9,888 bytes.
Both checkpoint sizes were unchanged.

The full optimized and checked Linux suites passed 1,163 tests each
(1,154 existing and nine new), with zero unfreed blocks in the checked
run. All 61 examples and 42 output contracts passed. The hosted exchange
table above covers Phase 1 only. The [Phase 3 results](#integrated-exchange)
cover the public API.

## Phase 3 engineering evidence

[Hosted run 52659974905](https://github.com/ikelaiah/mathlib-fp/actions/runs/52659974905)
tested the integrated library with FPC 3.2.2. The
[raw measurements](checkpoints-2.24.json) include all timing samples,
exchange errors, source hashes and archive checksums. The verification
commit was `8cd49ad219c25f7ffe4497f631bb2983994cb244`. It contained a
temporary workflow and launcher for this study. The production units
were unchanged from Phase 2.

### Archive and reader compatibility

The [Linux job](https://github.com/ikelaiah/mathlib-fp/actions/runs/52659974905/job/162965562247)
used a tar.gz file. The [Windows job](https://github.com/ikelaiah/mathlib-fp/actions/runs/52659974905/job/162966368915)
used a ZIP file. Both verified a checksum and the extracted file set
before compiling. They ran the checkpoint gates from
[the release runner](../tools/qualify_release.py). This was a focused
engineering run. Candidate and tag qualification still require the
entire workflow, including Linux network isolation and package checks.

The fixture gate regenerates [the independent Pascal bytes](../tests/DSPCheckpointFixtures.inc)
in memory and rejects any difference. The current writer re-encodes
a mixed stream of all eight kinds. A [separate consumer](checkpoints/LegacyReader.lpr)
reads the resulting bytes with the 2.23.0 model unit. It re-encodes
the first 449 bytes exactly and rejects each newer kind after reading
only its 24-byte header.

The archive has no Git history. The [build helper](checkpoints/build.py)
removes the three additions to the model unit in a temporary copy and
requires the LF-normalized SHA-256 of the tagged file before compilation.
The other numerical units come from the archive. If the older code
changes, the gate stops. Review the baseline before updating the helper.
An independent checked Linux build using **all** units from the
`v2.23.0` tag passed the same reader test with zero unfreed blocks.

### Fault detection

[The mutation runner](../tools/check_checkpoint_mutations.py) compiles a
clean control for each source unit and runs every affected method before
introducing one isolated change at a time. Each mutation must compile,
execute exactly one test, produce exactly one assertion failure with the
expected diagnostic and report zero errors. A crash or timeout fails the
gate.

| Injected fault | Expected failing method | Diagnostic |
| --- | --- | --- |
| Swap SOS delays | TestCanonicalFixtures | SOS delay order |
| Reverse the two SOS sections | TestCanonicalFixtures | SOS section order |
| Clear restored samples | TestCanonicalFixtures | restored history |
| Shift the oldest sample by one | TestDetachedHistory | oldest retained sample |
| Reset offset | TestCanonicalFixtures | restored phase |
| Clear started state | TestZeroSignalAndClosure | zero signal pending tail |
| Clear closed state | TestZeroSignalAndClosure | closed flag |
| Skip strict stability rejection | TestInvalidFixtures | accepted unstable SOS |
| Ignore caller cap at the SOS header | TestReadBudgets | SOS read limit |
| Ignore caller cap at the converter header | TestReadBudgets | resampler read limit |
| Skip payload CRC | TestInvalidFixtures | accepted corrupt checksum |

### Storage and allocations

Each row covers **both** 100 and 10,000 blocks of 192 inputs. Each duration
ran in a fresh optimized process. Each checkpoint pairs a two-section
SOS filter with one converter. All sizes are bytes. Live and peak use
the [Phase 1 process baseline](#storage-and-heap). The save and load
heap columns give the extra live heap above the start of each call pair,
sampled **after** each successful memory-manager allocation or reallocation.
A save starts with an empty memory stream. The load baseline includes
the saved bytes. These are separate peaks and should not be added.
Internal allocator transients, stack and RSS are outside the measurement.

| Target | Ratio | File | Live | Peak | Save calls | Save heap | Load calls | Load heap |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Linux | 2/3 | 586 | 3,040 | 9,888 | 9 | 5,056 | 13 | 2,720 |
| Linux | 1/512 | 131,274 | 264,064 | 924,032 | 10 | 397,568 | 13 | 524,768 |
| Win64 | 2/3 | 586 | 3,040 | 9,888 | 9 | 5,056 | 13 | 2,720 |
| Win64 | 1/512 | 131,274 | 264,064 | 924,032 | 10 | 397,568 | 13 | 524,768 |
| Win32 | 2/3 | 586 | 2,912 | 9,600 | 9 | 4,992 | 13 | 2,576 |
| Win32 | 1/512 | 131,274 | 263,920 | 923,696 | 10 | 397,472 | 13 | 524,592 |

[Allocation hooks](BenchmarkAllocations.pas) count calls to `GetMem`,
`AllocMem` and `ReAllocMem` only during the two saves or two loads.
The driver requires equal byte counts, live and peak heap and allocation
counts at both durations for a fixed configuration. Increasing the
recording from 19,200 to 1,920,000 inputs changed none of those values.

### Save and load latency

Median microseconds per pair from five batches, each lasting at least
250 ms using `GetTickCount64` and groups of 16 iterations. Each operation
warms up once. The measurement includes stream repositioning, validation,
encoding or decoding, and release of loaded models. Loading regenerates
the taps. Each timed save reuses the memory stream's capacity. Timing
excludes allocation hooks, file I/O and sample processing. Timer resolution
and runner load affect the numbers. There is no latency pass threshold.

| Target | Ratio | Save at 100 | Load at 100 | Save at 10,000 | Load at 10,000 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Linux | 2/3 | 2.77 | 9.23 | 2.76 | 9.02 |
| Linux | 1/512 | 4,171.88 | 5,171.88 | 4,171.88 | 5,270.83 |
| Win64 | 2/3 | 6.70 | 19.53 | 6.62 | 19.93 |
| Win64 | 1/512 | 4,890.62 | 6,833.33 | 4,890.62 | 6,833.33 |
| Win32 | 2/3 | 7.12 | 16.87 | 7.39 | 16.87 |
| Win32 | 1/512 | 4,875.00 | 6,500.00 | 4,875.00 | 6,520.83 |

### Integrated exchange

Each optimized reader consumed 12 producer checkpoints and suffixes in
each direction. The [return job](https://github.com/ikelaiah/mathlib-fp/actions/runs/52659974905/job/162970234288)
read both Windows packs on Linux. The columns use the
[same scaled error](#hosted-results) as Phase 1. Counts, encoded
checkpoint bytes and delay must match exactly. The sample gate is 1e−11
on these bounded fixtures.

| Writer → reader | Filtered | Before flush | Tail |
| --- | ---: | ---: | ---: |
| Linux → Win64 | 0 | 1.051e-15 | 8.295e-16 |
| Win32 → Win64 | 2.22e-16 | 1.234e-15 | 1.007e-15 |
| Linux → Win32 | 1.11e-16 | 8.81e-16 | 8.267e-16 |
| Win64 → Win32 | 1.11e-16 | 1.028e-15 | 8.723e-16 |
| Win32 → Linux | 2.22e-16 | 8.621e-16 | 8.267e-16 |
| Win64 → Linux | 0 | 1.051e-15 | 7.772e-16 |

### Regression checks

A [second job](https://github.com/ikelaiah/mathlib-fp/actions/runs/52661581856)
read the retained qualification logs, checked each recorded gate and
recovered Win32 details omitted from the initial job annotations.
All three targets passed 1,163 FPCUnit tests (Linux and Win64 at
`-O3`, Win32 at `-O2 -gl`), two mutation controls and all 11 faults.
The optimized and checked probes each passed 360 split cases, rejected
649 invalid inputs and matched all 12 local controls bit for bit.
Checked probes reported zero unfreed blocks. The 72 exchanged cases
preserved counts, delay and canonical bytes. The largest scaled error
was 1.234e−15 from Win32 to Win64.

Linux and Win64 ran all 61 examples and 42 output contracts. Win32
covered Example 60 separately. The writer, reader and control processes
matched on all three targets. The writer produced 1,602 samples. The
reader emitted 1,599 more before flushing 32, for 3,233 in total.

Local Linux runs from the tarball passed all 1,163 tests in normal,
optimized and checked builds with zero unfreed blocks in the checked
build. The SOS reference remained current. The resampler matched 22,662
reference outputs with maximum absolute error 2.45e−15 or less and
detected all eight existing faults. The shared allocation counter passed
the spectral and wavelet/DCT runs. The local clean ZIP also passed all
checkpoint gates, 61 examples and 42 output contracts.

The wider performance suite validated 34 rows. The five-call
`dense-gemm-large-auto` comparison triggered its 1.50 advisory at 1.58.
Three reruns of the same binary gave 0.94, 2.00 and 0.82. A separate
diagnostic used the [same inputs](PerformanceBenchmarks.pas), dimensions
127 × 129 × 65, six pairs of 48 warmed calls and alternating execution
order. Automatic/portable time ratios were 1.071, 1.550, 1.267, 0.926,
1.014 and 0.960. Median ratio was 1.04 and total time ratio was 1.12.
All matrix entries matched exactly. No dense kernel or advisory threshold
changed. Parallel multiplication
and FFT stayed below their advisory thresholds across all four suite runs.

### Candidate timing review

The [audited candidate](../docs/releases/2.24.0/qualification.md) passed
all 34 performance rows on both hosts. The same five-call comparison
measured 13.0 ms automatic and 12.2 ms portable per iteration on Linux
(ratio 1.07), and 9.4 ms and 12.4 ms on Win64 (ratio 0.76). Both were
below the unchanged 1.50 advisory. Compare timings within each run
because the hosts and timer resolution differ.

## Reproduce the study

Use Python 3 and Free Pascal 3.2.2 with the FCL units. From the repository
root, check the fixtures, exercise the public API and inject the faults.
For the historical prototype, run only the second command at commit
`755cdd9` and use `build-temp/checkpoints` for its output directory.

```sh
python3 benchmarks/checkpoints/fixtures.py --check
python3 benchmarks/checkpoints/run.py
python3 tools/check_checkpoint_mutations.py
```

Select the target with `--compiler /path/to/fpc`. The default run builds
optimized (`-O3`) and checked (`-Cr -Co -Ci -Ct -Sa -gh -gl`) executables
with `-B -FcUTF8`. It checks the heap trace of each checked process.
Generated files go under `build-temp/checkpoints224` unless `--out` is set.
Mutation logs go under `build-temp/checkpoint-mutations` unless
`--work-dir` is set. Use the [example commands](../docs/guides/domains/interchange.md#run-the-restart-example)
to compare the separate writer and reader with uninterrupted processing.

For every producer, copy only the contents of
`build-temp/checkpoints224/<target>/optimized/<target>/` into a separate
peer directory on both other hosts. Each numbered case contains the
checkpoint, suffix and four expected vectors. Use the recipient's compiler
to build a fresh optimized reader. For example, on Linux run

```sh
python3 benchmarks/checkpoints/run.py --replay-only \
  --peer exchange/win32 --peer exchange/win64
```

Repeat with the other two producers on each Windows target. A successful
integrated run ends with `Checkpoint integration passed`.
