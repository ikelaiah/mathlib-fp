# Truncated PCA feasibility on Win64

**Decision — proceed to design review for an opt-in, bounded fit.**
All three primary shapes passed the [prespecified criteria](../tasks/spec-2.20.md).
For dense data with a small leading space and a well separated tail, the
prototype saved both time and heap. Keep full PCA available. Small feature
counts gave mixed results and a slow spectrum exhausted the iteration limit.
No production API or default changed.

## Fit measurements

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

## Accuracy and failure behavior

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
shapes and spectra. Linux and integrated-library timings remain open.

Use the [reproduction commands](../tasks/spec-2.20.md#reproduction-and-layout)
from the repository root. Generated files stay under `build-temp/pca220/`.
