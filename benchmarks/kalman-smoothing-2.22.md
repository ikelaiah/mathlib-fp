# Fixed-interval Kalman smoothing on Win64 and Linux

For the 10,000-row sensor dropout workload, `SmoothMasked` cost 1.49 times
as much time per row as `ProcessMasked` on Win64 and 1.41 times as much on
Linux. Smoothing returned a smaller result. Both systems retained 2,800,288
additional heap bytes for the state trajectory versus 6,432,384 for the
filter's batch of states, innovations, channel indices and likelihoods.
The two calls answer different questions. For an online estimate with
bounded history, use [streaming filtering](masked-kalman-2.21.md).

## Measurements

The [Win64 report](kalman-smoothing-win64-2.22.json) and
[Linux report](kalman-smoothing-linux-2.22.json) record all samples,
CPU descriptions, compiler flags, input hashes and sampled moments.
These medians are microseconds per row. Compare calls within each host.
The measurements come from different machines and are not timing gates.

| Workload | Win64 1,000 | Win64 10,000 | Linux 1,000 | Linux 10,000 |
| --- | ---: | ---: | ---: | ---: |
| ProcessMasked, dropouts | 16.108 | 15.913 | 7.579 | 7.628 |
| Smooth, complete | 28.580 | 31.315 | 13.788 | 13.877 |
| SmoothMasked, all present | 28.942 | 29.604 | 13.931 | 13.991 |
| SmoothMasked, dropouts | 23.208 | 23.668 | 10.647 | 10.729 |
| SmoothMasked, all absent | 10.407 | 10.692 | 4.695 | 4.704 |

Peak and retained heap bytes matched across both systems at both sizes.
Allocation calls differed. The table shows one 10,000-row call.

| Workload | Win64 calls | Linux calls | Peak bytes | Retained bytes |
| --- | ---: | ---: | ---: | ---: |
| ProcessMasked, dropouts | 866,002 | 941,002 | 6,436,768 | 6,432,384 |
| Smooth, complete | 1,359,972 | 1,509,972 | 6,165,120 | 2,800,288 |
| SmoothMasked, all present | 1,369,972 | 1,519,972 | 6,165,600 | 2,800,288 |
| SmoothMasked, dropouts | 1,215,972 | 1,290,972 | 6,165,248 | 2,800,288 |
| SmoothMasked, all absent | 519,971 | 519,971 | 6,163,264 | 2,800,288 |

`SmoothingHistoryBytes` reported 95,952 and 959,952 bytes. This counts
binary64 means and covariances only. Each two-state pair takes 48 numeric
bytes. Per-row matrices, storage objects, alignment and temporary work
also contribute to the measured peak. Use the preflight to reject
oversized numeric histories and leave headroom for these additional costs.

## Method and checks

The [driver](KalmanSmoothingEvidence.lpr) repeats a ten-row
[two-state, three-channel fixture](../tests/KalmanSmoothingFixtures.inc).
Complete and all-present calls treat every finite value as observed,
including large control readings. Dropout masks cycle through every subset,
two consecutive empty rows and recovery. Hidden slots contain NaN. The
all-absent case predicts through the entire interval.

Each workload and length runs in a fresh process. Inputs, masks and the
initial filter are built before measurement. During the first call the
[single-threaded counter](BenchmarkAllocations.pas) intercepts GetMem,
AllocMem and ReAllocMem. Counts include resizes. The driver restores the
memory manager before collecting five uninstrumented timings with
QueryPerformanceCounter or CLOCK_MONOTONIC. Each trial starts from the
same state. Timing includes the public call and output construction.
Cleanup occurs between trials outside the timer.

Peak and retained bytes use the first call's FPC heap high-water mark
and current usage, respectively, minus current usage just before the call.
The high-water mark must exceed the previous peak. The output is still
live. These numbers exclude prebuilt input storage and do not measure
process RSS. Each workload passed the 9 to 11 times growth check for
allocation calls, peak and retained bytes when row count grew tenfold.

The first cycle's second outage sample (index 8) and final row matched
across systems in both mean components and all four covariance entries.
The maximum scaled difference was zero across these samples, within
`1e-11 * max(1, abs(Win64 value))`. These long intervals include later
cycles, so earlier estimates differ from a single ten-row interval.
The [public tests](../tests/TestKalmanSmoothing.pas) check all 28 states
of the short independent fixtures. The benchmark also checks terminal
filter parity, all-present parity, lower dropout position variance and
the prediction-only terminal position.

## Reproduction

Run at the repository root with FPC 3.2.2 on x86-64 and Python 3.11+.
The [Linux job](https://github.com/ikelaiah/mathlib-fp/actions/runs/51678585351/job/159748190390)
ran the same measurement code as Win64 at
[commit a422553](https://github.com/ikelaiah/mathlib-fp/commit/a4225534a306a19a0e76e0f0b2cb13a798f8a31a).
The runner uses `-B -O3 -FcUTF8 -Fusrc -Fitests` and writes its local
report under `build-temp/smoothing222/performance/`. The final command
compares the two recorded reports. Supply new report paths to compare
a fresh pair.

```text
python tools/test_kalman_smoothing_reference.py
python tools/generate_kalman_smoothing_reference.py --check
python tools/check_kalman_smoothing_mutations.py
python benchmarks/run_kalman_smoothing.py
python benchmarks/run_kalman_smoothing.py --compare benchmarks/kalman-smoothing-win64-2.22.json benchmarks/kalman-smoothing-linux-2.22.json
```
