# Truncated PCA on Linux and Win64

## Integrated library results

**The public fit passed on all three primary shapes on both systems.**
Use `TAnalysisKit.FitTruncatedPCA` for a small leading space with a
well-separated tail. For few features, nearly full rank or slow spectral
decay, consider `TAnalysisKit.PCA`. Both APIs remain explicit.

On 23 December 2026 (Sydney), [PR #91](https://github.com/ikelaiah/mathlib-fp/pull/91)
tested [feb2966](https://github.com/ikelaiah/mathlib-fp/commit/feb296620371576efd7c45b7950ba0391bfaf6a7).
The [Linux job](https://github.com/ikelaiah/mathlib-fp/actions/runs/51220506907/job/158209086509)
ran on an Intel Xeon 6975P-C with Ubuntu 24.04.5 x86-64 and Python 3.12.3.
Win64 used an Intel Core i7-11800H with Windows 11 and Python 3.13.5.
Both used FPC 3.2.2, `-B -O3`, default Pascal kernels and NumPy 2.2.6.
The [Linux samples](truncated-pca-integrated-linux-2.20.json) and
[Win64 replay](truncated-pca-integrated-win64-2.20.json) include input
hashes, per-case numerical errors, iterations and peak heap.

| Rows × features | k | Linux full / partial ms | Linux speedup | Win64 full / partial ms | Win64 speedup | Full / partial heap bytes | Heap saved |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 512 × 48 | 4 | 303.931 / 57.354 | 5.30× | 674.178 / 127.284 | 5.30× | 826,176 / 308,480 | 62.7% |
| 256 × 80 | 8 | 549.223 / 77.772 | 7.06× | 1216.377 / 175.097 | 6.95× | 761,504 / 284,800 | 62.6% |
| 64 × 96 | 4 | 269.798 / 17.068 | 15.81× | 605.499 / 37.057 | 16.34× | 306,944 / 107,648 | 64.9% |

The [driver](run_truncated_pca.py) used `--library` and the original
[activation criteria](../tasks/spec-2.20.md#frozen-experiment). Two passing
shapes were required on each host. Every primary shape cleared both 1.5×
speedup and 25% heap savings, with seven iterations per fit. The synthetic
spectra have leading values from 16 to 8 and a geometric tail from 2 to 0.1.
The gains apply to these workloads and builds.

Timings include centering, decomposition, diagnostics and training scores.
Input generation, file I/O, independent reference checks and held-out
transformation run outside the timer. Each method had one warm-up and
five fresh measured processes in alternating order. Ratios use unrounded
medians on the same machine. Peak heap is the FPC high-water mark above
live pre-fit allocations. All heap measurements matched across platforms.

The 32 × 4 control reached 1.02× on Linux and 0.73× on Win64, using 8.3%
more heap. The 1024 × 8 control reached 1.64× and 1.22× respectively,
using 23.6% less heap. Both controls used a block as wide as the feature
dimension and neither counted toward activation.

### Integrated numerical and mutation checks

Checked and optimized runs on each host covered 20 cases. Eleven fits
succeeded, eight invalid or insufficient-work cases returned the expected
errors, and a spectrum from 10 to 9 exhausted 32 iterations. The checked
runs verified zero unfreed blocks. Both hosts evaluated independent full
SVD references. The largest observed errors across successful public fits
are rounded up below.

| Error | Maximum across hosts | Limit |
| --- | ---: | ---: |
| Relative singular-equation residual, either side | 1.32e-10 | 1e-7 |
| Component orthogonality | 2.12e-14 | 1e-10 |
| Leading space | 1.87e-9 | 1e-5 |
| Relative sample variance | 1.35e-14 | 1e-7 |
| Explained fraction | 6.67e-16 | 1e-8 |
| Reconstruction error difference | 3.34e-16 | 1e-8 |
| Held-out projection | 5.33e-15 | 1e-10 |

An [earlier comparison](https://github.com/ikelaiah/mathlib-fp/actions/runs/51220110323)
found differences of up to two units in the last place in sample variance.
Storing the divisor `sqrt(n-1)` explicitly as Double before division
removed the difference. All 11 optimized public fit files, including
diagnostics and held-out projections, matched byte for byte when replaying
the verified Linux inputs on Win64. This observation is specific to these
inputs and machines. Tied spaces still admit different valid bases.

The [mutation runner](../tools/check_truncated_pca_mutations.py) detected
10/10 faults on both platforms. It checks centering, numerical rank, sample
variance, explained fraction, reconstruction, held-out centering, residual
tolerance, the second start, disagreement and the iteration cap. A control
must pass before each isolated change is evaluated. Detection requires a
failure in the designated assertion test. Compilation failures and runtime
errors fail the check. See the [reproduction commands](../tasks/spec-2.20.md#reproduction-and-layout)
and [worked example](../examples/56_truncated_pca.pas).

## Original prototype feasibility

**Decision — proceed to design review for an opt-in, bounded fit.**
All three primary shapes passed the [prespecified criteria](../tasks/spec-2.20.md)
on both platforms.
For dense data with a small leading space and a well separated tail, the
prototype saved both time and heap. Keep full PCA available. Small feature
counts gave mixed results and a slow spectrum exhausted the iteration limit.
No production API or default changed.

## Cross-platform activation decision

On 23 December 2026 (Sydney), [PR #91](https://github.com/ikelaiah/mathlib-fp/pull/91)
tested [4452f09](https://github.com/ikelaiah/mathlib-fp/commit/4452f09a2eb8d3c64f6eeefd67370ab478bf43fe)
against main at 59ac738. The [Linux job](https://github.com/ikelaiah/mathlib-fp/actions/runs/51175237464/job/158055188136)
used Ubuntu 24.04.5 x86-64, AMD EPYC 9V74 and Python 3.12.3.
Win64 used Windows 11, Intel Core i7-11800H and Python 3.13.5.
Both used FPC 3.2.2, default Pascal kernels and NumPy 2.2.6.

Each platform needed all numerical and failure checks plus two passing
primary shapes. A shape needed at least 1.5× speedup or 25% less peak
heap, with the other cost at most 1.20× baseline. **Both platforms
passed 3/3 and cleared both savings thresholds on every primary shape.**
Each fit used seven iterations. The heap measurements agreed to the byte.

| Rows × features | k | Linux full / partial ms | Speedup | Win64 full / partial ms | Speedup | Heap saved on both |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 512 × 48 | 4 | 370.859 / 69.514 | 5.34× | 606.485 / 107.813 | 5.63× | 62.7% |
| 256 × 80 | 8 | 676.071 / 94.500 | 7.15× | 1090.992 / 155.789 | 7.00× | 62.6% |
| 64 × 96 | 4 | 321.554 / 20.829 | 15.44× | 526.661 / 32.270 | 16.32× | 65.0% |

The [Linux report](truncated-pca-linux-2.20.json) and
[Win64 replay](truncated-pca-win64-replay-2.20.json) retain five samples
per method after one discarded run. Compare medians within each host.
Linux used CLOCK_MONOTONIC and Windows used QueryPerformanceCounter.
The 32 × 4 control gave 1.06× and 1.02× respectively and used 9.8% more
heap. The 1024 × 8 control gave 1.84× and 1.90× and used 23.6% less heap.
Neither control counted toward the decision.

### Identical inputs and numerical checks

The [first Linux run](https://github.com/ikelaiah/mathlib-fp/actions/runs/51174703021)
and an independent Win64 rerun also passed all three primary shapes.
Generating inputs from the same seeds on different hosts can change low
bits. The archived Linux inputs and locally generated Win64 inputs differed
in 18 of 20 hashes, with a maximum absolute difference of 3.22e-15.
For the table above, Win64 read the exact Linux binary64 inputs after
checking file lengths and SHA-256 hashes. Each host computed its own
reference SVD. Both full and partial Pascal output hashes matched on
every successful fit in these optimized builds. This observation applies
to the tested builds and inputs.

| Worst partial-fit error over 11 successful cases | Linux | Win64 replay | Limit |
| --- | ---: | ---: | ---: |
| Relative singular equation residual, either side | 1.32e-10 | 1.32e-10 | 1e-7 |
| Component orthogonality | 2.13e-14 | 2.13e-14 | 1e-10 |
| Leading space | 1.80e-9 | 8.81e-10 | 1e-5 |
| Relative sample variance | 3.24e-14 | 3.24e-14 | 1e-7 |
| Explained fraction | 2.45e-15 | 2.17e-15 | 1e-8 |
| Reconstruction error difference | 3.34e-16 | 1.12e-16 | 1e-8 |
| Held-out projection | 1.07e-14 | 1.07e-14 | 1e-10 |

Both checked builds reported zero unfreed blocks in all 56 processes.
All eight invalid or insufficient-work cases returned their expected
errors without a model. The separate slow-spectrum case exhausted 32
iterations on both systems. The [replay instructions](../tasks/spec-2.20.md#reproduction-and-layout)
also work with a fresh workflow artifact.

## Original Win64 fit measurements

Win64, 19 December 2026, Intel Core i7-11800H, Windows 11, FPC 3.2.2
`-B -O3`, default Pascal kernels. The baseline is
[`TAnalysisKit.PCA`](../src/MLLib.Analysis.pas) at 59ac738.
The [prototype](TruncatedPCAPrototype.pas) uses the same Jacobi SVD on a
p by b projection. At each step, it reorthogonalizes a left block twice,
updates the right basis from the projected SVD and checks the retained
singular equations. The primary runs used b = k + 4 and took seven steps.

| Rows × features | k | Full ms | Partial ms | Speedup | Full heap bytes | Partial heap bytes | Heap saved |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 512 × 48 | 4 | 593.347 | 107.530 | 5.52× | 826,176 | 308,384 | 62.7% |
| 256 × 80 | 8 | 1,076.920 | 144.843 | 7.44× | 761,504 | 284,704 | 62.6% |
| 64 × 96 | 4 | 537.079 | 32.173 | 16.69× | 306,944 | 107,552 | 65.0% |

[Raw samples, input hashes and errors](truncated-pca-win64-2.20.json)
come from the run including the supplementary controls. Each method had
one discarded run followed by five fresh processes in alternating order.
The table uses medians and ratios of unrounded medians. The
[runner](TruncatedPCAEvidence.lpr) times a single fit with
QueryPerformanceCounter. Both calls include centering and training scores.
The partial call also computes a reconstruction diagnostic. Loading the
prepared matrix, checking outputs and scoring held-out rows are outside
the interval. Heap is FPC MaxHeapUsed after fit minus CurrHeapUsed before
fit. Every fit exceeded the pre-fit high-water mark. This excludes the
live input. The figures describe FPC allocations. Process working set
was outside the measurement.

Two extra controls use the [existing benchmark](PerformanceBenchmarks.pas)
sine/cosine formula evaluated in NumPy. Both used one step with b = p.
They are excluded from the activation count.

| Rows × features | k | Full ms | Partial ms | Full heap bytes | Partial heap bytes |
| --- | ---: | ---: | ---: | ---: | ---: |
| 32 × 4 | 2 | 0.1752 | 0.1667 | 6,176 | 6,784 |
| 1024 × 8 | 4 | 18.7185 | 10.4895 | 265,088 | 202,528 |

The smallest case used 9.8% more heap and its sub-millisecond timings
overlapped. The longer control saved time while reducing the row dimension.
Neither control demonstrates a reduction in feature-space width.

A separate repeat reproduced the three primary speedups within 1% and
gave only 0.76× on the smallest control. Across all 20 cases, the two
reports agreed exactly after excluding elapsed times and speedups.

## Original Win64 accuracy and failure behavior

Python 3.13.5 and NumPy 2.2.6 generated the binary64 inputs and evaluated
an independent full-spectrum SVD. The primary spectra have k singular
values from 16 down to 8 and a geometric tail from 2 to 0.1. The
[driver](run_truncated_pca.py) checks both methods against the reference
and uses the fitted basis for direct score checks. Three held-out rows
have shifted means. The following maxima cover all eleven successful
prototype cases, including the controls.

| Error | Maximum | Limit |
| --- | ---: | ---: |
| Mean, absolute | 0 | 1e-12 |
| Singular value, relative | 1.75e-14 | 1e-7 |
| Sample variance, relative | 3.50e-14 | 1e-7 |
| Explained fraction, absolute | 2.73e-15 | 1e-8 |
| Component orthogonality | 2.14e-14 | 1e-10 |
| Left and right equation residuals, relative | 2.16e-14 and 1.32e-10 | 1e-7 |
| Leading space | 1.96e-9 | 1e-5 |
| Reconstruction error difference from optimum | 2.23e-16 | 1e-8 |
| Training and held-out scores, absolute | 1.78e-15 and 9.77e-15 | 1e-10 |

Values are rounded up. A relative gap of 1e-6 at k produced the largest
subspace error. For repeated values across the cutoff, the check requires
all strictly larger directions and excludes directions outside the tied
space. Repeats inside the retained block, a rank-four matrix, a constant
column and a tail down to 1e-10 also passed.

The checked build enabled range, overflow, I/O, assertion and heap checks.
All 56 processes reported zero unfreed blocks. Successful models replayed
byte for byte within each build. The global random seed stayed unchanged.
The driver checked zero energy, insufficient rank, both invalid rank
bounds, both invalid iteration bounds, nonfinite data and exhaustion after
one step. None returned a model.

## Limits and next decision

The stress spectrum from 10 down to 9 did not converge within 32 steps.
The full reference remained usable. Expose exhaustion explicitly and keep
the full method available to callers who require it. A fixed initial block
may miss a leading direction even when the residual is small. Before
production, review independent start checks, scaling and the experimental
1e-12 block-relative rank cutoff. Restrict any speed claim to measured
shapes and spectra. The [integrated results](#integrated-library-results)
above cover the public API with the additional checks.

Use the [reproduction commands](../tasks/spec-2.20.md#reproduction-and-layout)
from the repository root. Generated files stay under `build-temp/pca220/`.
