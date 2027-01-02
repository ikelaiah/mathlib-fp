# Whole batches with reusable Double workers

For repeated products on these hosts, start with a team of two or four
and time the whole job. For one product, every team tested cost more
than the best existing call. These are mathlib-fp measurements on
prepared, contiguous matrices with native AVX2.

## Public API results

Times in milliseconds include team creation, all calls and final shutdown.
The baseline selects the fastest median of serial blocked and fresh-thread
calls requesting 1, 2, 4 and 8 workers in each process. Each cell reports
the median across three processes. The [hosted run](https://github.com/ikelaiah/mathlib-fp/actions/runs/53239129431)
used four logical CPUs per job. [Linux](worker-batches-linux-integrated-2.34.csv)
reported an Intel Xeon 6973P-C and [Win64](worker-batches-win64-integrated-2.34.csv)
an Intel Xeon Platinum 8370C.

| Host | M × K × N | Products | Best existing | Team 2 | Team 4 | Team 8 |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Linux | 127 × 129 × 65 | 1 | 0.618 | 0.698 | 0.707 | 0.931 |
| Linux | 127 × 129 × 65 | 8 | 4.784 | 4.742 | 4.419 | 4.857 |
| Linux | 127 × 129 × 65 | 64 | 38.137 | 37.199 | 35.838 | 35.720 |
| Linux | 128³ | 1 | 0.852 | 0.967 | 0.973 | 1.165 |
| Linux | 128³ | 8 | 6.802 | 6.711 | 6.564 | 6.886 |
| Linux | 128³ | 64 | 57.029 | 55.081 | 51.493 | 52.638 |
| Win64 | 127 × 129 × 65 | 1 | 0.972 | 1.363 | 2.030 | 2.841 |
| Win64 | 127 × 129 × 65 | 8 | 7.764 | 6.665 | 6.504 | 7.678 |
| Win64 | 127 × 129 × 65 | 64 | 62.086 | 47.518 | 46.570 | 47.216 |
| Win64 | 128³ | 1 | 1.486 | 1.620 | 2.288 | 3.377 |
| Win64 | 128³ | 8 | 11.857 | 9.300 | 10.754 | 10.968 |
| Win64 | 128³ | 64 | 97.628 | 72.870 | 69.857 | 70.677 |

All six combinations of shape and team size improved the 64-product
case in at least two processes on each host. For 128³ with four workers
the measured elapsed time fell by about 10% on Linux and 28% on Win64.
Scheduling and worker count matter. Eight workers oversubscribe these
hosts and lost on both eight-product Linux cases.

## Cost and limitations

The caller's Free Pascal heap grew by 640, 1,344 and 2,912 bytes for
teams of 2, 4 and 8 on Linux, and 352, 544 and 1,056 on Windows.
The immediate post-close deltas were 32, 64 and 224 bytes on both
systems. These snapshots include runtime bookkeeping. The checked
test builds separately check for unfreed blocks at exit. The readings
exclude native stack reservations and kernel resources. A team retains
one slot per worker and two events and a thread per helper. No input
or result buffers are retained across calls.

The [prototype run](https://github.com/ikelaiah/mathlib-fp/actions/runs/53238799285)
also met the [batch criterion](../tasks/spec-2.34.md#whole-batch-protocol)
on [Linux](worker-batches-linux-proto-2.34.csv) and
[Win64](worker-batches-win64-proto-2.34.csv). On a [shared Linux VM](worker-batches-local-proto-2.34.csv)
none of the teams passed. On that VM, 64 uneven products took 77.944 ms
with the best existing configuration and 124.074 ms with the fastest
retained team. Do not extrapolate the hosted wins to a different
machine or workload. See also the [initial study](workers-2.34.md).

## Reproduction

Use FPC 3.2.2 on an AVX2-capable Linux x86-64 or Win64 host. Python 3
builds the [runner](WorkerBatches.lpr) with `-B -O3 -dMFP_DENSE_AVX2`.
Each path receives the same series of independent inputs and poisoned
output buffers. The harness checks each output against `MultiplyInto`
after timing. It uses three rotating samples per case per process.

```sh
python3 benchmarks/worker_batches.py
python3 benchmarks/worker_batches.py --prototype --out build-temp/workers/prototype.csv
python3 benchmarks/worker_batches.py --read benchmarks/worker-batches-linux-integrated-2.34.csv benchmarks/worker-batches-win64-integrated-2.34.csv
```
