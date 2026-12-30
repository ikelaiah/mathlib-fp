# Streaming DSP checkpoint feasibility for 2.24.0

[Phase 2 integration](#phase-2-integration) uses the library directly.
The original study below records the results for the isolated prototype.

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
table above covers Phase 1 only. Repeat the exchange and run separate
timing, allocation and fault tests on the integrated library during
[engineering qualification](../tasks/todo-2.24.md#3-establish-engineering-evidence).

## Reproduce the study

Use Python 3 and Free Pascal 3.2.2 with the FCL units. From the repository
root, check the generated fixtures and run the integrated suite. For the
historical prototype, run only the second command at commit `755cdd9`
and use `build-temp/checkpoints` for its output directory.

```sh
python3 benchmarks/checkpoints/fixtures.py --check
python3 benchmarks/checkpoints/run.py
```

Select the target with `--compiler /path/to/fpc`. The default run builds
optimized (`-O3`) and checked (`-Cr -Co -Ci -Ct -Sa -gh -gl`) executables
with `-B -FcUTF8`. It checks the heap trace of each checked process.
Generated files go under `build-temp/checkpoints224` unless `--out` is set.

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
