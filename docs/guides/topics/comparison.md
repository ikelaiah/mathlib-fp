# Choosing a Pascal numerical library

**Reviewed 1 January 2027** for mathlib-fp and 30 December 2026
for mrMath and numerik.
The other entries retain their 3 October 2026 review. This shortlist
compares documented workflows, compiler support and licensing.
See the [mathlib-fp 2.35.0 API](../../reference/api/reference-2.35.0.md)
and the [sensor workflow](#choosing-for-a-sensor-workflow) for a worked
comparison with mrMath and numerik.

## GitHub-hosted projects

| Project | License and compiler | Areas of strength | Notes |
| ------- | ------------------- | ---------- | ----------------- |
| [mrMath](https://github.com/mikerabat/mrmath) | Apache-2.0; Delphi and Free Pascal source | Dense linear algebra (LU, QR, Cholesky, SVD), statistics, dimensionality reduction, wavelets, singular spectrum analysis and threaded matrix operations | A broad matrix and machine-learning toolkit, with hand-optimized assembly, AVX, and FMA paths. Its documentation describes target-specific builds and setup. |
| [numerik](https://github.com/ariaghora/numerik) | MIT; Object Pascal with a Lazarus package | Single-precision `TMultiArray`, broadcasting, slicing, array operations, matrix multiplication, and SVD | Brings multidimensional-array semantics to Object Pascal; can use OpenBLAS/LAPACK for BLAS acceleration. |
| [pas-core-math](https://github.com/joaopauloschuler/pas-core-math) | MIT; Free Pascal 3.2.2+ | CORE-MATH scalar functions for binary32 and binary64, with correctly-rounded results as the design goal | A specialist project for high-quality scalar math, with an x86-64 Linux focus. |
| [FastMath](https://github.com/neslib/FastMath) | Simplified BSD; Delphi | Single-precision scalar operations, 2D/3D/4D vectors, small matrices, and quaternions | Designed for graphics and SIMD workloads. Its `Fast*` routines make speed-oriented approximations available as a distinct choice. |
| [CAI Neural API](https://github.com/joaopauloschuler/neural-api) | LGPL-2.1 with a custom linking exception; current master targets Free Pascal/Lazarus, and Delphi users are directed to tag v2.0.0 | Neural-network training and inference, with AVX/AVX2/AVX512 CPU paths and optional OpenCL | A dedicated machine-learning API with CPU and GPU acceleration paths; the project provides a Delphi-compatible release tag alongside its current FPC branch. |
| [MPArith](https://github.com/JulStrat/MPArith) | Free Pascal and Delphi source; terms are in [`copying_we.txt`](https://github.com/JulStrat/MPArith/blob/master/copying_we.txt) | Arbitrary-precision integer, rational, real, and complex arithmetic | A multiprecision collection with test programs, demos, and calculator examples alongside its numeric units. |
| [mathlib-fp](https://github.com/ikelaiah/mathlib-fp) | MIT, native Free Pascal 3.2.2+ | 13 domains including exact arithmetic, linear algebra, DSP, statistics, time series and machine learning | Supports [filtered rate conversion](../domains/engineering.md#filtered-sample-rate-conversion) and [streaming checkpoints](../domains/interchange.md#streaming-dsp-checkpoints). Version 2.29.0 adds [multi-axis statistics](../domains/algebra.md#reduce-multiple-axes). 2.28.0 added [axis permutation](../domains/algebra.md#reorder-array-axes). 2.27.0 added [single-axis statistics](../domains/algebra.md#reduce-one-array-axis). 2.26.0 added [array broadcasting](../domains/algebra.md#calibrate-multidimensional-arrays). 2.25.0 added [low-pass design and complex FIR response in hertz](../domains/engineering.md#fir-design-and-response-in-hertz). No mandatory third-party numerical runtime. |

## Specialized GitHub projects

These projects focus on precision-specific arithmetic needs.

| Project | License and compiler | Areas of strength | Notes |
| ------- | ------------------- | ---------- | ----------------- |
| [TIntX](https://github.com/Xor-el/IntXLib4Pascal) | MIT; Free Pascal 3.0+ and Delphi 2010+ | Arbitrary-precision integers, including fast multiplication, division, and base conversion | A focused big-integer library with transform-based fast algorithms and support for both major Pascal compiler families. |
| [BigDecimalMath](https://github.com/benibela/bigdecimalmath) | LCL-style LGPL with an explicit linking exception in the source; Free Pascal `objfpc` mode | Arbitrary-precision BCD floating point, arithmetic, rounding, square root, and power | Provides decimal multiprecision operations in an Object Pascal unit. |
| [DelphiBigNumbers](https://github.com/rvelthuis/DelphiBigNumbers) | BSD-2-Clause; Delphi-first | Arbitrary-precision integer, decimal, and rational types | Combines assembly optimizations with pure-Pascal equivalents. The author's notes also describe an FPC build using `PUREPASCAL` and small unit-name adjustments. |

The [DFF Library](https://www.delphiforfun.org/Programs/Library/Default.htm)
is another community-catalogued resource, with material on big floating-point
values, big integers, and astronomical calculations. Its
[community listing](https://github.com/juliomar/awesome-delphi#math) links to
the upstream collection.

## Related projects distributed elsewhere

| Project | License and compiler | Areas of strength | Notes |
| ------- | ------------------- | ---------- | ----------------- |
| [FPC NumLib](https://www.freepascal.org/daily/packages/numlib/numlib/index.html) | Included in the FPC distribution; package notices use the FPC modified-LGPL linking exception | Classic routines for determinants, eigenvalues, integration, ODEs, roots, linear systems, special functions, and splines | A long-standing part of the FPC ecosystem, derived from Eindhoven NUMLIB work. Its configurable `ArbFloat` and flat-array/pointer-overlay interfaces offer low-level control. The upstream source is on GitLab. |
| [DMath](https://www.unilim.fr/pages_perso/jean.debord/tpmath/tpmath.htm) | LGPL-2.0; Delphi, FPC, and Lazarus builds are listed by the project | Scientific routines including special functions, distributions, linear algebra, optimisation, integration/ODEs, FFT, random numbers, and regression | A broad scientific collection with an established history; LMath extends its procedural core for Free Pascal and Lazarus. |
| [JEDI Math](https://sourceforge.net/projects/jedimath/) | MPL-1.1; project lists Delphi, Kylix, FPC, and Lazarus | Matrices/vectors, regression, geometry, physics, equation rendering, and ray tracing | A community project spanning mathematical and graphical areas, including tools for physics and visualization. |
| [LMath](https://sourceforge.net/projects/lmath-library/) | Mostly LGPL-3.0; the `lmDSP` package is identified as GPL; Free Pascal/Lazarus | Numerical analysis, probabilities, matrices, optimisation, equations, integration, FFT, regression, statistics, graphics, and components | Source-only Pascal with Lazarus packages and no external library requirement. SourceForge lists version 0.6.1 and an update in October 2025; package-specific license notices identify the terms for each component. |
| [OptiVec](https://www.optivec.com/) | Commercial; compiler-specific Delphi products and a Lazarus/Free Pascal product for 64-bit Windows; 90-day trial | Vendor describes 4,000+ vector, matrix, and complex functions, plus statistics, FFT, fitting, interpolation, and matrix decompositions | A vendor-supported, performance-oriented engineering and scientific toolkit with hand-optimized routines. The vendor lists version 8.4.3. |
| [AMath and DAMath](https://www.wolfgang-ehrhardt.de/misc_en.html#amath) | Permissive terms stated in the source distribution; Delphi and FPC source | Elementary and special functions, distributions, quadrature, root finding, and complex functions | A specialist collection with function-level reference material and implementation notes. |
| [MtxVec Core Edition](https://www.dewresearch.com/products/mtxvec/core/) | Commercial; full-source Delphi edition, with separate C++/.NET products | Dense vector/matrix numerics, statistics, and signal processing | A supported commercial Delphi option; Core Edition can be built without external DLLs. |
| [ALGLIB for Delphi](https://www.alglib.net/download.php) | Free Delphi/FPC edition is for personal and academic use; commercial edition is available | Broad optimization, interpolation, linear algebra, FFT, statistics, and data-analysis algorithms | A wide algorithm catalog with Pascal interfaces to a C core; the free Delphi edition includes precompiled binaries. |

## Choosing for a sensor workflow

Suppose a recorder samples at 48 kHz. You want to keep a 2.4 kHz
component, suppress a 9.6 kHz component and preserve delay across blocks.
The choice depends on which part of that job you need the library to own.

| Need | Where to start | What to check |
| --- | --- | --- |
| Filter a live channel in Free Pascal on 2.24.0 | [mathlib-fp 2.24.0](https://github.com/ikelaiah/mathlib-fp/releases/tag/v2.24.0) | `TSignalKit.DesignFIRLowPass(0.1, 64, wtHamming)` uses cycles per sample and **order**. Use `TStreamingFIR` across blocks. For SOS filters and resamplers, [Example 60](../../../examples/60_streaming_dsp_checkpoints.pas) shows restart in another process. |
| Specify the same design in Hz and measure the response | [mathlib-fp 2.25.0](../domains/engineering.md#fir-design-and-response-in-hertz) | `TDSPKit.DesignFIRLowPassHz(65, 48000, 4800)` takes **tap count**, returns 32 samples of delay and defaults to Hamming. `EvaluateFIRResponse` returns complex gain at requested frequencies. |
| Analyze many recordings as matrices using Delphi or FPC | [mrMath feature list](https://github.com/mikerabat/mrmath/blob/87059cc10d243662bf4ef2f52e0d5213a6579766/Readme.md) | Look at its singular spectrum analysis, wavelets, incremental PCA and threaded matrix operations. Check compiler and CPU support for the selected kernels. |
| Apply Double calibration factors across trials and samples in 2.26.0 | [mathlib-fp array guide](../domains/algebra.md#calibrate-multidimensional-arrays) | [Example 62](../../../examples/62_array_calibration.pas) uses immutable row-major arrays, copying slices and trailing-axis broadcasting. Keep channels last for a [C] vector. |
| Center each channel separately for each trial | [mathlib-fp 2.27.0](../domains/algebra.md#reduce-one-array-axis) | [Example 63](../../../examples/63_center_trials.pas) subtracts `A.Mean(1, True)` from [trial, sample, channel] data. Retaining the sample axis keeps the means aligned with trials. |
| Convert a channel-first recording to trial matrices | [mathlib-fp 2.28.0](../domains/algebra.md#reorder-array-axes) | [Example 64](../../../examples/64_reorder_trials.pas) uses `PermuteAxes([2,1,0])` before slicing out a trial and calling `ToMatrix`. |
| Estimate a shared baseline and spread for each channel | [mathlib-fp 2.29.0](../domains/algebra.md#reduce-multiple-axes) | [Example 65](../../../examples/65_channel_statistics.pas) reduces trial and sample axes together, retaining the channel dimension. |
| Slice a channels × samples × trials array and broadcast calibration factors | [numerik examples](https://github.com/ariaghora/numerik/blob/f687102ac26d36391813bc52157af415877b36ec/README.md) | The documented multidimensional array uses single precision. Check the optional BLAS dependencies and the precision needed by your filter. |

For calibration, put channels last in [trials, samples, channels] to
use one factor vector of shape [channels]. If the source order is
[channels, samples, trials], reshape the factors to [channels, 1, 1].
Keep the readings in that order to compute per-channel means with
`Mean(1)`. The result has shape [channels, trials]. To pass readings
to code expecting [trials, samples, channels], use `PermuteAxes([2,1,0])`.
In Example 64 that gives a mean of 17 for trial 1, channel 0.
Reshaping alone gives 4.75 because the flat sequence stays unchanged.

For a consumer that needs only one matrix, a direct fill can save memory.
In the [Linux measurements](../../../benchmarks/axis-permutation-2.28.md),
extracting one 8192 × 8 matrix used 524,512 extra heap bytes. Reordering
all 16 trials took 8,388,928 bytes before matrix extraction. These
measurements compare approaches within mathlib-fp. They provide no
speed ranking against mrMath or numerik.

When the question is how much a channel varies across the entire
recording, include changes between trials. In [trial, channel, sample]
order, `A.PopulationVariance([0,2])` gives 45 for the first channel
in Example 65. Averaging the two trial variances gives only 9.
In the [2.29 Linux measurements](../../../benchmarks/multi-axis-2.29.md#engineering-results),
the direct calculation used 288 extra heap bytes for an 8 MiB array
with eight channels. Permutation and reshape followed by a single-axis
reduction used 8,388,928 bytes. Both measurements include the result.
For adjacent axes, a simple reshape can already share the readings.

The [array checks](../../../benchmarks/arrays-2.26.md) compare shape
rules and numerical results with NumPy. They do not measure relative speed.

[Example 61](../../../examples/61_fir_response.pas) measures gains of
0.99989675 and 0.00002029 at those two frequencies. The [wider sweep](../../../benchmarks/fir-2.25.md)
found a stopband gain as high as 0.00182743 on a 100 Hz grid.
If you need a guaranteed attenuation over an entire band, verify the
specification separately. The example compares two ways of using
mathlib-fp. No other library was timed or tested for that example.

For later stages in the same pipeline, mathlib-fp supports
[partial sensor readings](../domains/time-series.md#missing-observations),
[fixed-interval smoothing](../domains/time-series.md#fixed-interval-kalman-smoothing),
[truncated PCA](../domains/machine-learning.md#truncated-pca) and
[cosine and wavelet transforms](../domains/applied-numerics.md#cosine-and-wavelet-transforms).

## Position

mathlib-fp is intended as a general-purpose numerical library for Free Pascal
with four deliberate characteristics: an MIT licence with no paid tier, a
complete implementation in Object Pascal source within this repository, no
mandatory third-party numerical runtime, and documentation and qualification
material organised as a learning path. It is designed as an FPC-first,
Lazarus-focused project. These describe mathlib-fp's approach; other projects
bring strengths in areas such as SIMD performance, multi-precision arithmetic,
array semantics, and Delphi support.

## Current limitations of mathlib-fp

The [array API](../../reference/capabilities.md) covers elementwise
Double arithmetic. Slices copy their data. Writable views and automatic
type promotion are unavailable. The [2.27.0 reduction API](../domains/algebra.md#reduce-one-array-axis)
reduces one explicit axis of finite Double values. It returns shaped
integer indices for extrema and supports sample and population statistics.
The [2.29.0 overloads](../domains/algebra.md#reduce-multiple-axes)
accept multiple axes for sum, mean, variance and standard deviation.
Extrema and index queries still require one axis. Axis permutation
is available for Double arrays only and does not create a writable view.
In the [reduction measurements](../../../benchmarks/array-reductions-2.27.md#phase-3-engineering-evidence),
a sample-axis mean of 8 MiB of readings used 1,152 extra heap bytes on
Linux x86-64. Exporting and gathering used 8,455,360 bytes and ran
faster on that host. With the same data, the public mean took 1.20
times the export time on Linux x86-64, 2.13 times on Win64 and 3.01 times
on Win32. These timings compare two Pascal approaches. NumPy supplied
reference values for correctness.

- **Compiler focus:** mathlib-fp targets Free Pascal 3.2.2+ in `objfpc` mode;
  Delphi compatibility is not claimed.
- Dense matrix multiplication supports explicit workers. Contiguous Double
  products can also use [AVX2](../domains/portable-performance.md#opt-in-avx2-double-multiplication) or SSE2 on Windows and Linux x86-64 when enabled at
  build time. See [SSE2 selection](../domains/portable-performance.md#opt-in-sse2-double-multiplication). Factorizations and FFTs remain serial. The library provides
  no thread pool, automatic worker dispatch, GPU or distributed backend.
- **Precision and algorithms:** typed dense kernels cover single and double
  real and complex values, while many higher-level workflows are double-only.
  Version 2.17.0 adds exact integers and rationals with a 131,072-bit
  cap per component. Dense numerical algorithms continue to use their
  documented floating-point types. The SVD returns full compact factors,
  partial eigensolvers target largest magnitude, and optimisation uses
  dense models.
- The 2.18 wavelet and cosine plans accept one-dimensional double arrays.
  Wavelets use periodic extension only. For symmetric extension, wavelet
  packets, biorthogonal filters or multidimensional DCT, check those exact
  requirements when evaluating another package.
- **Specialist workflows:** the stable catalogue does not include survival or
  factor analysis, robust covariance, advanced equiripple/IIR design,
  or general decomposition and model-graph persistence.
  Other listed projects cover some of these areas as part of their own focus.

## Small p-values

For a chi-squared test, check the upper tail directly. For example, at
100 with two degrees of freedom, the CDF rounds to one but the p-value is
about 1.93 × 10⁻²². The [2.29.1 correction](../../releases/2.29.1/workflow-qualification.md)
preserves that probability. Use the same statistic, degrees of freedom
and unrounded output when comparing libraries. No cross-library speed or
accuracy comparison was made for this case.

Version 2.30.0 also evaluates [natural log probabilities](../domains/probability.md#report-log-probabilities).
At 1,600 and 2,000 with two degrees of freedom both ordinary outputs
underflow. Compare the log results against −800 and −1000, respectively.
Comparing two zeros would miss an implementation that loses the distinction.

## Evaluating MtxVec Core

The [Core Edition description](https://www.dewresearch.com/products/mtxvec/core/)
in the October review covers a commercial Delphi source edition with
dense numerics, statistics and signal processing. Both projects allow a
deployment without mandatory numerical DLLs in the configurations described
above. mathlib-fp targets Free Pascal under MIT. Verify the precise edition,
compiler, licensing and optional backend before choosing a product.

| Decision | What mathlib-fp provides | What to establish on the selected MtxVec installation |
| --- | --- | --- |
| Ship a self-contained application | FPC 3.2.2 and Lazarus 4.8 consumers, no licence key | Compile a clean Delphi Core project, record linked libraries, redistribution terms and any required add-ons |
| Calibrate real vectors repeatedly | [AddInto, ScaleInto and AxpyInto](../../../src/AlgebraLib.VectorKernels.pas), finite input checks and reusable destinations | Match Double inputs, validation and aliasing. Count temporaries for both expressions and reusable outputs |
| Report log power in reusable buffers | [2.31.0](../domains/algebra.md#transform-real-vectors) adds checked real transforms and in-place output | Check zero power, unchanged output on failure and allocations alongside timing. [Calibration and report timings](../../../tasks/spec-2.31.md#phase-2-results) compare two Pascal implementations |
| Multiply prepared Double matrices | [Public call timings](../../../benchmarks/avx2-integrated-2.33.md) compare AVX2 with SSE2 using the same compensated summation | Match validation, output reuse, worker count, compensation and hardware when testing MtxVec. These timings compare two mathlib-fp builds only. |
| Solve changing loads with fixed coefficients | [Keep an LU or Cholesky factor](../domains/dense-linear-algebra.md#solve-repeated-systems) and solve one or many columns per call. Each result owns its storage. | Compare time to the first answer, complete batches, allocation costs and forward and backward error on the same systems. The [2.35.0 study](../../../benchmarks/repeated-solves-2.35.md) compares mathlib-fp revisions only. |
| Reuse workers for many Double products | [`TDenseDoubleTeam`](../domains/portable-performance.md#reuse-workers-for-double-products) keeps a caller-selected team for synchronous calls. The [batch study](../../../benchmarks/worker-batches-2.34.md) includes startup and shutdown. | Compare complete batches against the best worker count for each library. Include output reuse, rounding, error handling and thread lifetime. The study measures mathlib-fp configurations only. |
| Solve many systems | [Typed dense kernels and reusable factors](../domains/dense-linear-algebra.md), opt-in parallel products and selected Double SSE2 and AVX2 paths | Time the first and subsequent right-hand sides separately with the same precision, residual bound and thread count |
| Read one interleaved channel | [Managed strided views](../domains/algebra.md#read-interleaved-channels) in 2.32.0 retain the source and support reversed slices | Compare view construction, source lifetime, overlap and repeated reductions against gathering once. Record peak bytes for the entire report |
| Analyze a recording | [FFT plans, streaming filters and resampling](../domains/engineering.md) | Match normalization, sample rate, phase, boundary handling and plan reuse. Identify any separate DSP purchase |
| Report extreme test results | [Log gamma and chi-square tails](../domains/probability.md#report-log-probabilities) from 2.30.0 | Check direct log output and numerical error, including nonintegral shapes. Record whether an additional statistics package is required |
| Deploy at scale | [Documented limits](../../project/health.md) on sparse, spectral and statistical workflows | Record supported targets, solver choices, peak memory, fallback behavior and available support for the application |

In the [channel study](../../../benchmarks/channel-2.32.md), direct access
saved one 2 MiB sample buffer for 262,144 frames. For eight passes over a
32-channel recording, gathering once was faster on both Linux x86-64 and Win64. This comparison
uses the same mathlib-fp reduction kernel on both paths.

These questions are open for an equivalent licensed installation. No
MtxVec implementation, timing, accuracy or optional module was independently
tested here. The [2.31 workflow](../../releases/2.31.0/workflow-qualification.md) measures the effect of input validation on a complete log-power report. The [2.30 vector measurements](../../../benchmarks/vector-2.30.md)
use a separate NumPy comparison. The [benchmark protocol](../../../benchmarks/competitive.md)
describes the evidence needed for a direct comparison.

## Engineering differentiators

mathlib-fp maintains several documentation and verification practices that are
part of its release process:

- versioned web and offline documentation built from the same reviewed sources
  as the repository Markdown;
- beginner recipes and domain learning routes that lead with the double-real,
  allocating path;
- a machine-readable capability inventory (`capabilities.json`) that drives a
  human-readable status page;
- a qualification programme with accuracy budgets, independent references,
  adversarial fixtures, and release-specific evidence reports;
- runnable documentation examples whose claimed output is checked.

These are described as characteristics of mathlib-fp; this page does not
assert that no other compared library does similar things.

## Comparison policy

This page is informational, not advertising. It is reviewed at least once per
major release and dated. The project summaries draw on upstream project pages, source
repositories, release archives, and license notices; they summarize what each
project documents and are not independent compiler tests or performance
benchmarks. A missing compatibility claim means it was not verified here, not
that the project cannot work on that compiler. Package-specific license
differences are called out where the upstream project documents them. No
library is declared superior on the basis of raw function counts.

## Sources

- FPC NumLib — [unit reference](https://www.freepascal.org/daily/packages/numlib/numlib/index.html) and [official FPC source tree](https://gitlab.com/freepascal.org/fpc/source/-/tree/main/packages/numlib).
- DMath and LMath — [DMath/TPMath project page](https://www.unilim.fr/pages_perso/jean.debord/tpmath/tpmath.htm), [DMath SourceForge metadata](https://sourceforge.net/projects/dmath/), and [LMath releases and README](https://sourceforge.net/projects/lmath-library/files/LMath/).
- GitHub projects — upstream repositories for [mrMath](https://github.com/mikerabat/mrmath), [numerik](https://github.com/ariaghora/numerik), [pas-core-math](https://github.com/joaopauloschuler/pas-core-math), [FastMath](https://github.com/neslib/FastMath), [CAI Neural API](https://github.com/joaopauloschuler/neural-api), [MPArith](https://github.com/JulStrat/MPArith), [TIntX](https://github.com/Xor-el/IntXLib4Pascal), [BigDecimalMath](https://github.com/benibela/bigdecimalmath), and [DelphiBigNumbers](https://github.com/rvelthuis/DelphiBigNumbers).
- Other upstream sources — [JEDI Math](https://sourceforge.net/projects/jedimath/), [OptiVec](https://www.optivec.com/), [AMath/DAMath](https://www.wolfgang-ehrhardt.de/misc_en.html#amath), [MtxVec Core Edition](https://www.dewresearch.com/products/mtxvec/core/), and [ALGLIB Free Edition](https://www.alglib.net/download.php).
- DFF Library — [community listing](https://github.com/juliomar/awesome-delphi#math) and [upstream collection](https://www.delphiforfun.org/Programs/Library/Default.htm).
- mathlib-fp — [repository](https://github.com/ikelaiah/mathlib-fp), [2.35.0 qualification](../../releases/2.35.0/qualification.md), [2.25.0 FIR measurements](../../../benchmarks/fir-2.25.md) and the in-repository [capability inventory](../../reference/capabilities.md).
