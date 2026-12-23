# Masked Kalman filtering on Win64 and Linux

For a long stream, call `Predict` and `UpdateMasked` and discard old
diagnostics. On this two-state tracker the additional peak Pascal heap
stayed at 6,752 bytes when the stream grew from 1,000 to 10,000 rows.
`ProcessMasked` retained the whole trajectory and used 6,436,768 peak
bytes for 10,000 rows with dropouts. It also offered rollback across the
whole block. A sequence of streaming calls commits one call at a time.

## Measurements

The table gives median microseconds per row for 10,000 rows. The heap
columns give additional bytes on **both** systems. See the raw
[Win64](masked-kalman-win64-2.21.json) and
[Linux x86-64](masked-kalman-linux-2.21.json) results for all samples,
CPU identifiers, final values and source hashes.

| Workload | Win64 µs/row | Linux µs/row | Peak at 1,000 | Peak at 10,000 | Live at 10,000 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Complete, `Process` | 24.74 | 13.47 | 605,728 | 6,005,728 | 6,000,896 |
| Complete, `ProcessMasked` | 22.04 | 11.58 | 788,768 | 7,844,768 | 7,840,384 |
| Changing masks, `ProcessMasked` | 17.34 | 8.10 | 647,968 | 6,436,768 | 6,432,384 |
| Changing masks, streaming | 18.94 | 8.71 | 6,752 | 6,752 | 1,056 |
| All missing, `ProcessMasked` | 3.39 | 1.74 | 369,088 | 3,681,088 | 3,680,384 |

The complete masked result includes an index vector and individual
diagnostic arrays per step. It used about 31% more peak heap than the
existing rectangular batch result at 10,000 rows. Even an all-missing
batch returns a state mean and covariance per row. Different processors,
allocator behaviour and runner load affect timings. These samples do
not establish a general speed advantage or a timing requirement.

## Method

[The driver](run_masked_kalman.py) builds the [Pascal program](MaskedKalmanEvidence.lpr)
with FPC 3.2.2 and `-O3`. It starts a fresh process for each length and
workload. Each process repeats a ten-row [fixture](../tests/MaskedKalmanFixtures.inc)
with three observation channels, correlated noise and a two-dimensional
state. The complete calls consume every value of `MKComplete`, including
its deliberately large control values. The dropout calls apply the
`MKDropout` masks to the same matrix, replacing hidden entries with NaN.
The sequence includes all eight subsets, two consecutive gaps and recovery.
The gap case disables every channel.

The first pass records the heap and final values. Five subsequent calls
start from the same initial filter and use a monotonic clock. Timing covers
the public calls and result construction. Streaming includes row extraction,
explicit prediction and likelihood accumulation. Input construction and
release of the final result occur outside the timed interval.

The baseline is `GetFPCHeapStatus.CurrHeapUsed` after allocating the
configuration, initial state, measurements, masks and row buffer. Peak is
`MaxHeapUsed` after the call minus that baseline. The driver checks that
the call exceeded the earlier high-water mark. Live bytes use
`CurrHeapUsed` while the final state and result are still held. These are
Pascal heap measurements. They exclude prebuilt inputs, stack space and
other process memory. Streaming retains only the last diagnostic here.

The driver checks the six-value state size, finite results, zero all-gap
likelihood and exact final agreement within each pair of equivalent calls.
It allows up to 4 KiB streaming growth and a factor of 9 to 11 for batch
memory when row count increases tenfold. These checks apply to this fixed
fixture and compiler. The two recorded platforms agreed exactly on all ten
final likelihoods, means, covariance matrices and both heap metrics.

## Numerical checks and reproduction

The [public tests](../tests/TestMaskedKalman.pas) compare every diagnostic
with 21 independent joint Gaussian reference steps. The absolute error
limit is `1e-11 * max(1, abs(reference))`. The
[checklist](../tasks/todo-2.21.md) separates the original adapter errors
from the public checks. All 13 isolated faults triggered their designated
assertions on both hosts, including erroneous channel order, dropped noise
correlations, incorrect likelihood dimension, snapshot aliasing and loss
of rollback. Compilation errors and unexpected exceptions fail the check.

Run from the repository root on Win64 or Linux x86-64 with Python 3 and
FPC on PATH. The default report is `build-temp/kalman221/performance/results.json`.

```sh
python tools/test_masked_kalman_reference.py
python tools/generate_masked_kalman_reference.py --check
python tools/check_masked_kalman_mutations.py
python benchmarks/run_masked_kalman.py
python benchmarks/compare_masked_kalman.py
```

The [comparison script](compare_masked_kalman.py) defaults to the recorded
reports. Pass `--linux path` or `--win64 path` to compare a new run. It
requires matching build flags, compiler versions and input hashes. It checks
each final value against the Win64 run with a scaled tolerance of 1e-11 and
reports heap differences without requiring identical allocators.

The [Linux job](https://github.com/ikelaiah/mathlib-fp/actions/runs/51323830486/job/158553529647)
ran the checked and optimized public tests, mutations and benchmark at
[38bfe31](https://github.com/ikelaiah/mathlib-fp/commit/38bfe313cfd97fe9ae38622aac70417a3b38c3c9).
The result files record SHA-256 digests with LF line endings.
