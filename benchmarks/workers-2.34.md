# Reusing workers for repeated Double matrix products

**Advance to an opt-in design experiment.** In the [predeclared comparison](../tasks/spec-2.34.md),
reusing a team beat both starting a new team and running serially on two
AVX2 workloads, 127 × 129 × 65 and 128³ with eight workers. This does
not establish eight as an optimal count. Four retained workers took less
time on both Linux runs. The portable build had no repeatable cross-host
win, and the local VM was inconsistent.

For Phase 2, compare against the fastest existing configuration for
each workload, including fewer workers. Time whole batches directly.
Preserve the default and limit the initial design to a caller-owned
team serving synchronous products. Resolve ownership, cancellation,
result visibility, failure cleanup and retained memory before offering
a public API. No production code changed in this study.

## Primary hosted measurements

[Linux](workers-linux-2.34.csv) and [Win64](workers-win64-2.34.csv)
each reported four logical CPUs on an Intel Xeon Platinum 8573C.
Both jobs ran the [same benchmark revision](https://github.com/ikelaiah/mathlib-fp/commit/5e83cce3f44eb0922d69e6faaa0f5f21caecc47e).
We verified the [original run](https://github.com/ikelaiah/mathlib-fp/actions/runs/53236473157)
against its [archived sample checksums](https://github.com/ikelaiah/mathlib-fp/actions/runs/53237367318).
The timing rule requires at least 1.15× over fresh threads and 1.05× over
serial in the same process, twice in three processes on each host. Of the
24 cases with multiple active workers, Linux passed two and Windows 13.
Both common cases passed all three processes on both hosts.

### Eight active workers with AVX2

Warm times in milliseconds, products per second and paired gains are
medians of three process results. Each process pairs calls before
computing its gain. Ratios can differ from dividing the displayed times.

| Host | M × K × N | Serial | Fresh | Reused | Products/s | Fresh / reused | Serial / reused |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Linux | 127 × 129 × 65 | 0.979 | 0.933 | 0.703 | 1,422 | 1.27× | 1.38× |
| Win64 | 127 × 129 × 65 | 1.000 | 2.773 | 0.721 | 1,387 | 3.86× | 1.37× |
| Linux | 128³ | 1.544 | 1.278 | 1.046 | 956 | 1.19× | 1.48× |
| Win64 | 128³ | 1.585 | 3.019 | 1.099 | 910 | 2.81× | 1.44× |

| Host | Shape | Setup ms | First reused ms | Close ms | Calls to match fresh | Calls to match serial |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Linux | 127 × 129 × 65 | 0.208 | 0.725 | 0.265 | 3 | 2 |
| Win64 | 127 × 129 × 65 | 2.246 | 0.765 | 0.374 | 2 | 10 |
| Linux | 128³ | 0.196 | 1.098 | 0.244 | 3 | 2 |
| Win64 | 128³ | 2.193 | 1.083 | 0.384 | 2 | 6 |

### Choosing a worker count

Eight workers oversubscribe both hosts. The fixed-count result overstates
the benefit for callers free to tune the current API. On Linux, four
fresh workers took 0.751 ms on the uneven product and 1.101 ms on 128³.
Retaining four reduced these to 0.702 ms and 1.031 ms, respectively.
On Win64, two fresh workers took 1.174 ms and 1.547 ms. Retaining two
reduced these to 0.743 ms and 1.119 ms. Four retained workers were
slightly faster than eight on 128³ on both hosts.

The 64³ Win64 result illustrates why startup matters. Requesting eight
used only two workers. The warm AVX2 product took 0.235 ms with the
team versus 0.588 ms with fresh threads, yet serial took 0.253 ms.
The estimated crossover against serial was 140 products. Requesting
two instead dropped it to 24.

Two Linux process medians regressed more than 5% against fresh threads.
These were portable 64³ with eight requested and two active in process
two, and AVX2 128³ with two workers in process three. Neither case
qualified. Win64 had no such regression. Neither host showed a
multi-worker regression over 5% against serial in this panel.

## Replication

The [complete repeat](https://github.com/ikelaiah/mathlib-fp/actions/runs/53237755878)
used the same code on [Linux](workers-linux-repeat-2.34.csv) with an Intel
Xeon Platinum 8573C and [Win64](workers-win64-repeat-2.34.csv) with an AMD
EPYC 7763. Each reported four logical CPUs. Linux passed five cases and
Windows 13. Both primary cases passed again. The table uses eight workers
and the same process medians as above.

| Host | Shape | Fresh / reused | Serial / reused | Reused ms | Products/s | Calls to match fresh / serial | Passing processes |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Linux | 127 × 129 × 65 | 1.28× | 1.36× | 0.637 | 1,569 | 3 / 2 | 3 of 3 |
| Win64 | 127 × 129 × 65 | 3.47× | 1.25× | 0.878 | 1,139 | 2 / 19 | 3 of 3 |
| Linux | 128³ | 1.19× | 1.45× | 0.932 | 1,072 | 3 / 2 | 2 of 3 |
| Win64 | 128³ | 2.76× | 1.35× | 1.116 | 896 | 2 / 6 | 3 of 3 |

On AMD, two retained workers took 0.774 ms on the uneven product,
faster than eight at 0.878 ms. For 128³, four retained workers were
fastest on both systems. Two additional AVX2 cases passed on both hosts
in the repeat, 64³ with two and four requested workers. Neither passed
on both hosts initially. The only multi-worker regression above 5% in
the repeat was portable 127×129×65 against fresh threads on Linux in
process three with eight workers. The paired slowdown was about 18%.

GitHub truncated the annotations for the initial measurements. The
archived logs supplied the full samples and both SHA-256 digests matched.
An [intermediate rerun](https://github.com/ikelaiah/mathlib-fp/actions/runs/53236945643)
passed the checks but its logs also truncated data, so it contributes
no timings. The complete repeat retained the CSVs as workflow artifacts.
The six checked-in panels contain 5,760 sample triplets including first
calls, with all 17,280 measured products checked for bitwise equality.

To reproduce the cross-host decision from the complete hosted panels,
run the following from the repository root. The detailed CSV includes
every process, both crossover estimates and the regression flags.

```sh
python3 benchmarks/summarize_workers.py benchmarks/workers-linux-2.34.csv benchmarks/workers-win64-2.34.csv benchmarks/workers-linux-repeat-2.34.csv benchmarks/workers-win64-repeat-2.34.csv --details worker-results.csv
```

## Reproduce the study

From the repository root on Linux x86-64 or Win64 with native AVX2,
Python 3 and FPC 3.2.2 on the path, run

```sh
python3 benchmarks/worker_study.py --suite
python3 benchmarks/worker_study.py --out build-temp/workers/host.csv
python3 benchmarks/summarize_workers.py build-temp/workers/host.csv --details build-temp/workers/results.csv
python3 tools/test_worker_study.py
```

Use `python` on Windows and `--compiler` with a full path to `fpc.exe`
if needed. The [driver](worker_study.py) creates a disposable copy of
[the dense unit](../src/AlgebraLib.DenseKernels.pas) in the output directory.
It adds a dispatch choice after the existing work limit, partition setup
and floating-point state capture. It fails if the hook locations change.
Only the benchmark sees this unit. Both parallel paths still validate the
same arguments, allocate the same partition array and execute the same row
kernel. The original path includes one inactive dispatch check.

The [team](WorkerStudyTeam.pas) starts one fewer helper than requested
and runs partition zero on the caller. Each helper has dedicated wake and
completion events. The caller waits for readiness during setup and joins
every helper during teardown. The team is idle during both baseline calls.
For a request of eight on 64³, the caller pays for seven helpers, wakes
one and leaves six idle. At 32³ all parallel calls bypass dispatch.
One-worker and serial fallback cases cannot qualify.

The [harness](WorkerReuse.lpr) alternates two prepared matrix pairs. It
poisons the output before each call, rotates the three paths and checks
every output bit against `MultiplyInto` after stopping the clock. The
timings include validation, scheduling and computation. They exclude
data preparation and the reference check. Sample zero measures the first
call for a given team and shape within the process, so the CPU and library
may already be warm. Use the setup and close times on that row only once.
Each panel contains 960 triplets from the two builds, three processes per
build, five shapes, four worker settings and eight samples per setting.

The [analysis](summarize_workers.py) takes the median of seven paired
baseline/reuse ratios in each process. Throughput is 1,000 divided by
the median warm reuse time in milliseconds. A slowdown flag means the
paired median reuse time exceeds the corresponding baseline by over 5%.
For each baseline, subtract its first-call time from the sum of setup,
first reused call and shutdown. Divide this extra cost by the difference
of the two warm medians, round up and add one for the first call. The
minimum is one. A blank estimate means no sustained saving. These are
estimated break-even counts for repeated calls on prepared inputs.
They do not include work performed between calls.

## Safety and limits

Checked builds enable range, overflow, I/O, assertion and heap checks.
The program also runs its probes in each optimized build. Each subprocess
has a 180-second timeout. The probes exercise

- startup failure at each helper position, clean joins and zero live
  helpers after destruction
- cancellation before dispatch and a synchronized cancellation with a
  helper already running
- 32 rounds of multiple helper exceptions, selecting the lowest
  failing partition after all workers finish, followed by 256 successful
  dispatches with changing active counts
- changes to rounding mode and active worker count on uneven rows,
  a cancelled matrix dispatch and a successful aliased product afterward.

On the local Linux VM the [test runner](WorkerReuseTests.lpr) also
passed all nine existing [parallel multiplication tests](../tests/TestParallelMultiply.pas)
in both checked builds. Each completed 66 retained dispatches on the
runner thread, including worker overflow propagation. Independently
created caller threads still use the ordinary dispatch. Both checked
runs ended with zero unfreed heap blocks. The unmodified library
passed all 1,245 tests separately.

This is a single-owner experiment. Cancellation skips work that has yet
to start. A running task must cooperate. The dense kernel itself does
not poll inside a partition, and the serial fallback bypasses team
cancellation. The study makes no promise to preserve a partially written
destination on cancellation. It does not test concurrent callers sharing
one team, arbitrary tasks, nested scheduling, persistent memory budgets
or bounded cancellation latency inside a large product.

## Local variation

The Debian 13 VM reported an AMD EPYC 9V74, five available CPUs and a
four-CPU quota. No case passed the timing rule on its [first panel](workers-local-2.34.csv).
The [repeat](workers-local-repeat-2.34.csv) passed two cases, AVX2 on
128³ with four workers and portable Pascal on 127×129×65 with two.
The first run read heap summaries from process output. The repeat used
the hosted driver's separate heap logs. The Pascal program and timing
order were identical. The two panels had 14 and 18 process medians over
5% slower than fresh threads out of 72 multi-worker comparisons each.
This variation limits any recommendation for shared or CPU-limited VMs.
