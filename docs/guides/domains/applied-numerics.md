# Applied numerics and data workflows

Version 1.8 adds applied DSP, statistical inference, typed data analysis,
local random state, scalar and multivariate state-space models, bounded
expressions, and versioned model persistence without introducing new vector or
matrix containers. The original design decisions and the audited 1.7/1.8 gap
closure are in the [applied-numerics design record](../../design/applied-numerics-1.8.md)
and [release gap-closure record](../../design/release-1.8-gap-closure.md).

The DCT and wavelet plans are stable as of 2.18.0. Other APIs on this page
are stable unless marked otherwise. The capability
inventory lists the broader roadmap families that remain unsupported.

## 60-second workflow

```pascal
uses
  MathBase.SharedTypes, EngineeringLib.DSP, StatsLib.Streaming;

var
  Signal: TDoubleArray;
  Spectrum: TSpectralEstimate;
  Summary: TOnlineStatistics;
  I: Integer;
begin
  Signal := TDoubleArray.Create(0, 1, 0, -1, 0, 1, 0, -1);
  Spectrum := TDSPKit.Welch(Signal, 4, 2, 8);
  Summary := TOnlineStatistics.Create;
  for I := 0 to High(Spectrum.Power) do
    Summary.Add(Spectrum.Power[I]);
  Writeln('mean spectral power = ', Summary.Mean:0:6);
end.
```

Expected output:

```text
mean spectral power = 0.083333
```

The complete [applied pipeline example](../../../examples/19_applied_data_pipeline.pas)
joins DSP, streaming statistics, polynomial fitting, typed PCA/k-means++, and
Kalman filtering without private array conversions.

## Choose a transform or convolution

| Task | API | Selection guidance |
| --- | --- | --- |
| General complex DFT | `TDSPKit.Transform` | Radix-2 for power-of-two lengths; portable Bluestein otherwise |
| Repeated fixed-length complex DFT | `TFFTPlan` | Prepare once, reuse `ExecuteInto` and caller-owned arrays; arbitrary lengths use cached Bluestein state |
| Real input spectrum | `TDSPKit.RealTransform` | Returns the same shared complex array used by other complex kernels |
| Image/grid transform | `TDSPKit.Transform2D` | Uses `IDenseComplexMatrix`; rows then columns |
| Small convolution | `TDSPKit.Convolve(..., cmDirect)` | Lowest setup cost; exact documented output length |
| Larger convolution | `TDSPKit.Convolve(..., cmFFT)` | Lower asymptotic cost; small rounding differences are expected |
| Default convolution | `cmAutomatic` | Fixed `Length(A)*Length(B)` threshold, independent of timing and CPU |
| Select taps and inspect complex gain (2.25.0 development) | [`TDSPKit.DesignFIRLowPassHz`](engineering.md#fir-design-and-response-in-hertz) and `EvaluateFIRResponse` | Cutoff and probe points in hertz, delay in samples |
| Repeated causal FIR blocks | `TStreamingFIR` | State is exactly `tap count - 1` prior samples |
| Independent FFT batches | `TransformBatch` | One result per input; single- and double-complex overloads |
| Finite block convolution | `TOverlapAddConvolver` | Returns each block plus a final `Flush` tail |
| Continuous same-size blocks | `TOverlapSaveConvolver` | Returns one output per input sample and retains `tap count - 1` history |
| Dyadic wavelet analysis | `HaarTransform` | Portable orthonormal Haar transform; length must be a power of two |
| Cosine coefficients for a whole block | `TDCTPlan` (2.18.0) | Any positive length, including odd and prime lengths |
| Selectable depth and local detail bands | `TWaveletPlan` (2.18.0) | Periodic Haar, Db2, Db4 or Db8 with at least one factor of two per level |

Forward transforms use `exp(-2*pi*i*k*n/N)`. `fnBackward`, the default, leaves
the forward transform unscaled and divides the inverse by `N`. `fnForward`
does the reverse, `fnUnitary` applies `1/sqrt(N)` in both directions, and
`fnNone` does not scale either direction. `DFTReference` is the small
correctness oracle, not the throughput path.

`Convolve` returns `Length(A)+Length(B)-1` samples. `Correlate` reports lags
from `-(Length(B)-1)` to `Length(A)-1`. Empty convolution input produces an
empty result. Inputs must be finite.

Overlap-add and overlap-save snapshot their impulse response, validate a whole
block before advancing state, and expose state only through copied
`Tail`/`History` values. `Reset` restores zero state. Use overlap-add plus
`Flush` for a finite sequence; use overlap-save where every block must have
the same length as its input. Both accept the deterministic direct/FFT
selection enum and are compared with direct convolution in the test oracle.

## Spectral analysis and filters

### Reusable FFT and reversible STFT

`TFFTPlan` owns its transform length, twiddle/chirp tables, and scratch. Call
`Execute` when a new result array is convenient; call `ExecuteInto` with a
pre-sized destination for repeated work. Forward sign and the four
`TFFTNormalization` choices match `TDSPKit.Transform`. Inputs and outputs must
have exactly the prepared length and contain finite values. Exact in-place
array use is supported. One plan rejects overlapping calls with `EDSPError`;
separate plans can run concurrently. Create a plan before a repeated loop and
release it with `Free` in a `try/finally` block.

`TSTFTPlan` fixes sample count, frame length, hop, and an existing symmetric
window at construction. It uses full unshifted complex spectra and pads with
`FrameLength - 1` samples on the left, then enough zeros on the right to retain
the final partial frame. `LeftPadding`, `RightPadding`, and `FrameCount` report
that geometry. Unlike the legacy `ShortTimeFourierTransform`, which emits only
complete frames, its output is paired with `Synthesize`/`SynthesizeInto` to
reconstruct every original sample using weighted overlap-add. This matrix is
an unscaled STFT, not a PSD; use `Periodogram` or `Welch` for power estimates.

The same window and hop are required to synthesize an analyzed matrix. Each
frame must have conjugate-paired bins, with real DC and (for even frame lengths)
real Nyquist values. Edit both members of a pair together. `AnalyzeInto`
accepts an exact-shape dense matrix or writable view; `SynthesizeInto` accepts
an exact-length destination. Both preserve the destination on validation or
numerical failure. Pre-sized warm `Into` calls reuse plan storage and allocate
nothing. A plan is mutable workspace and rejects overlapping/reentrant use;
create one plan per concurrent execution.

See the runnable [spectral edit and reconstruction example](../../../examples/42_spectral_plan_reconstruction.pas)
for repeated analysis, a symmetric bin edit, reconstruction, and residual
reporting.

- `Periodogram` produces a one-sided PSD with frequencies in caller-supplied
  sample-rate units.
- `Welch` averages overlapping, windowed segment periodograms.
- `ShortTimeFourierTransform` returns a typed dense complex matrix whose rows
  are frames and columns are complete transform bins.
- `CrossSpectrum` returns complex cross power and magnitude-squared coherence.
- `AnalyticSignal` uses the standard doubled-positive-frequency convention.
- `GetWindowMetrics` reports coherent gain, equivalent noise bandwidth in bins,
  and RMS gain.
- `ResampleLinear` and `ResampleRational` provide deterministic interpolation
  helpers. They are not anti-alias filters; low-pass first when downsampling
  content above the new Nyquist frequency. For a fixed rate change with
  integrated filtering and consistent block boundaries, see the
  [2.23.0 API](engineering.md#filtered-sample-rate-conversion).
- `DesignButterworthLowPass` creates a second-order normalized low-pass
  biquad. `TStreamingBiquad` uses transposed direct form II and zero initial
  state.

For a higher-order IIR filter, `DesignButterworthSOS` and
`DesignChebyshevISOS` return a cascade of normalized second-order sections
(SOS). The response overloads accept a prototype order from 1 through 12, a
sample rate in hertz, and either one cutoff for low/high-pass or two ordered
cutoffs for band-pass/band-stop. Band-pass and band-stop total order is twice
the prototype order. Edges must be strictly between DC and Nyquist. Chebyshev
Type I additionally takes a passband-ripple value in `(0, 12]` dB; its
passband peak is normalized to one. Butterworth critical edges are at
`1/sqrt(2)` gain. Digital edge prewarping preserves the specified edge
frequencies.

`TDSPKit.AnalyzeSOSStability` reports the maximum pole radius, strict stability,
and unit-circle margin. `EvaluateSOSResponse` returns complex responses in
caller-specified hertz from DC through Nyquist. Each `TBiquadCoefficients`
section represents
`(B0 + B1*z^-1 + B2*z^-2) / (1 + A1*z^-1 + A2*z^-2)`; the denominator constant
is one. Designers return real conjugate-paired sections rather than expanding
a high-order polynomial.

`TStreamingSOSFilter.Create` snapshots finite stable coefficients and begins
with zero state. `ProcessBlock` uses transposed direct form II and preserves
state between calls. `State` returns copied `[z1,z2]` pairs, and
`RestoreState` resumes a stream from a finite snapshot of the same length.
`Reset` returns to zero state. A complete invalid or overflowing block leaves
the previous state unchanged. Copying the value record gives an independent
future stream; callers must synchronize concurrent access to one record.
Filter designs or responses outside the finite supported range raise
`EDSPError` rather than silently clipping coefficients.

See the runnable [SOS IIR workflow](../../../examples/43_sos_iir_filter.pas)
for response/stability inspection and a two-tone signal processed in multiple
blocks. In 2.24.0, use the [SOS checkpoint adapter](interchange.md#streaming-dsp-checkpoints)
to save the coefficients and delays together for a process restart.
The existing `DesignButterworthLowPass` and `TStreamingBiquad` remain
available for a single second-order section.

Normalized cutoff is cycles/sample in `(0, 0.5)`. FIR and biquad processing
assume zero state after construction or `Reset`. A complete invalid block is
rejected before state advances, including arithmetic overflow; spectral
estimators reject a zero-energy window. Independent state records are
reentrant; concurrent mutation of the same state is not safe.

## Cosine and wavelet transforms

Version 2.18.0 adds two fixed-length plans for one-dimensional
real double arrays. Both live in `EngineeringLib.DSP`. The following
example uses 96 samples, which allow five levels because 96 = 3 × 2⁵.

```pascal
program DetailBands;
{$mode objfpc}{$H+}
uses MathBase.SharedTypes, EngineeringLib.DSP;
var
  Plan: TWaveletPlan;
  X, C: TDoubleArray;
begin
  SetLength(X, 96);
  X[7] := 1.0;
  Plan := TWaveletPlan.Create(Length(X), wfDb4, 5);
  try
    C := Plan.Analyze(X);
    WriteLn('approximation count = ', Plan.ApproximationCount);
    WriteLn('finest detail starts at ', Plan.DetailOffset(1));
    Plan.SynthesizeInto(C, C);
    WriteLn('restored sample = ', C[7]:0:6);
  finally
    Plan.Free;
  end;
end.
```

Expected output:

```text
approximation count = 3
finest detail starts at 48
restored sample = 1.000000
```

### Reading and editing bands

`MaximumLevels(N)` counts factors of two in a positive N. Odd lengths
return zero. Choose a depth L from 1 through that maximum. The layout is
`[a_L, d_L, ..., d_1]`. The first `N / 2^L` entries describe the coarse
approximation. For level j, `DetailOffset(j)` and `DetailCount(j)` both
equal `N / 2^j`. In the example, the approximation occupies indices 0–2,
the coarsest detail occupies 3–5 and the finest occupies 48–95.

| Family | Taps | Vanishing moments |
| --- | ---: | ---: |
| `wfHaar` | 2 | 1 |
| `wfDb2` | 4 | 2 |
| `wfDb4` | 8 | 4 |
| `wfDb8` | 16 | 8 |

At each level the filter starts at sample `2*k` and advances forward.
The low-pass taps use minimum phase with the large taps first. For M taps
the high-pass convention is `g[j] = (-1)^j h[M-1-j]`. Indices wrap modulo
the active length, even when one filter spans several periods. Joining
unequal endpoints can create large detail coefficients near that boundary.
Other packages may circularly shift the bands. Check phase and signs with
an impulse before exchanging coefficients. Full-depth Haar agrees with
`TDSPKit.HaarTransform` on power-of-two inputs.

### Choosing cosine normalization

Create `TDCTPlan.Create(N)` for any N ≥ 1. Call `C := Plan.Execute(X, dkII)`
and `Plan.ExecuteInto(C, C, dkIII)` to reconstruct in place. The default
`dnOrthonormal` preserves energy. Its forward scale on the cosine sum is
`1/sqrt(N)` for DC and `sqrt(2/N)` elsewhere. DCT-III is its transpose.
With `dnNone`, DCT-II doubles every sum and DCT-III weights DC once and
the remaining terms twice. Divide the result of the pair by `2*N`.

### Reuse and accuracy

`Execute`, `Analyze` and `Synthesize` allocate their result. For repeated
calls, pre-size the destination to N and use the corresponding `Into`
method. Exact in-place use is supported. Warm calls allocate nothing.
Create one plan per concurrent operation and free it in a `finally` block.
Invalid geometry, overlapping calls, wrong lengths, nonfinite data and
numerical overflow raise `EDSPError`. Failed calls preserve the destination
and leave the plan reusable.

The tested relative L2 round-trip limits are `1e-12` for DCT and `1e-13`
for wavelets, through 65,536 samples. See [the compression example](../../../examples/55_wavelet_dct_compression.pas)
for a comparison after editing coefficients.

## Online and mergeable statistics

`TOnlineStatistics` uses weighted Welford/Pébay updates. Storage is O(1)
regardless of sample count.

```pascal
var
  Left, Right: TOnlineStatistics;
begin
  Left := TOnlineStatistics.Create(nfpReject);
  Right := TOnlineStatistics.Create(nfpReject);
  Left.AddWeighted(10, 2);
  Right.Add(20);
  Left.Merge(Right);
end;
```

`nfpReject` raises `EStreamingStatsError` on NaN or Infinity. `nfpIgnore`
leaves count, weight, mean, and moments unchanged. Weights must always be
finite and positive. `PopulationVariance` divides by total weight.
`SampleVariance` uses the reliability-weight denominator
`sum(w)-sum(w^2)/sum(w)` and requires effective sample size above one.

## Reproducible local random state

`TLocalRandom.Seeded` creates a xoshiro256** generator with four explicit
64-bit state words. `NextUInt64`, `NextUInt32`, `NextDouble`, `NextSingle`,
`NextInteger`, and `NextNormal` never use the RTL `RandSeed`. `Split` returns
the current stream as a child and jumps the parent by `2^128` states.

`GetState` and `SetState` support exact replay. The all-zero state is invalid.
This generator is suitable for simulation and deterministic sampling, not
cryptography. Give each thread its own state.

## Statistical inference and regression

`StatsLib.Inference` adds paired distribution operations and diagnostics:

- normal, exponential, and binomial `PDF`/`PMF`, `LogPDF`/`LogPMF`, `CDF`,
  `Survival`, `Quantile`, and caller-owned local-RNG `Sample`;
- normal, exponential, gamma, and binomial parameter estimates with
  likelihood, standard errors where identifiable, iteration status, and an
  explicit `Identifiable` flag;
- one-sample, paired, and Welch t tests, one-way ANOVA, contingency chi-square,
  Mann-Whitney U, and Bonferroni or Benjamini-Hochberg corrections; and
- SVD-based OLS diagnostics and logistic regression that reports separation
  or singular information through status and `Identifiable`.

Distribution endpoints follow their mathematical limits. Invalid parameters,
non-finite samples, degenerate designs, and inconsistent shapes raise
`EInferenceError`. Approximate p-values and standard errors are documented
diagnostics, not substitutes for a certified regulatory statistics package.
See the [statistics guide](statistics.md) for selection details.

## Typed data analysis

`MLLib.Analysis` uses `IDenseDoubleMatrix` directly, with observations in rows
and features in columns:

- `TAnalysisKit.PCA` centers data and delegates to the shared typed SVD.
  Components are rows, scores are observation rows, singular values descend,
  and explained ratios use total centered variance.
- [Truncated PCA](machine-learning.md#truncated-pca)
  fits k leading components with bounded work. [Example 56](../../../examples/56_truncated_pca.pas)
  applies the stored means to a second batch of temperature readings.
- `KMeansPlusPlus` uses seeded k-means++ initialization, deterministic
  tie-breaking, a finite iteration limit, and an inspectable `Converged`
  result.
- `CreateValidationSplit` and `KFoldAssignments` return reproducible row-index
  partitions. Preprocessing must be fitted on training rows only.
- `FitStandardization` learns finite column means and population scales from
  training data only; `TransformStandardized` applies that immutable snapshot.
- `FitBinaryLDA` uses the shared dense solve for the within-class scatter
  system. The optional non-negative ridge handles singular or nearly singular
  scatter.
- `HierarchicalCluster` supports single, complete, and average linkage with
  deterministic tie-breaking. `CutHierarchy` returns a requested flat cut.
- `FitClassificationForest` and `FitRegressionForest` build reproducible
  seeded bootstrap forests. Results include normalized impurity importance
  and OOB accuracy or OOB R-squared over rows receiving an OOB prediction.
- `TKDTree` owns an immutable typed-matrix snapshot. `Query` returns exact
  neighbours ordered by squared distance and then original row index.

All feature values must be finite. PCA needs at least two rows and non-zero
centered variance. K-means++, hierarchical clustering, and forests target
in-memory dense data. Forest feature importance is impurity-based and can
favour continuous or high-cardinality variables; OOB score can be based on
fewer than all training rows for small forests. The k-d tree is most useful
for exact low-dimensional queries; high dimensions weaken pruning.

## Scalar and multivariate state space

`TScalarKalmanConfiguration` defines transition, observation, process
variance, and measurement variance for a scalar linear-Gaussian system.
`TScalarKalmanFilter` owns only the current estimate and covariance.

`Process` returns estimates, posterior variances, innovations, innovation
variances, and log likelihood. It validates the complete measurement block and
updates a private working copy, so validation or numerical failure does not
partially advance the caller state. `Forecast` does not mutate the filter.
Covariance uses the Joseph update.

`TMultivariateKalmanConfiguration` snapshots dense transition, observation,
process-covariance, and measurement-covariance matrices.
`TMultivariateKalmanFilter` returns state means/covariances, innovations,
innovation covariances, per-block log likelihood, and observation forecasts.
Construction and updates validate dimensions, symmetry, and positive
definiteness where required. A complete measurement matrix is processed on a
working copy, so invalid input or a numerical failure leaves the filter
unchanged.

For [sensor dropouts](time-series.md#missing-observations)
select `UpdateMasked` for a correction after an explicit
prediction or `ProcessMasked` for one prediction per matrix row. A row with
no valid channels still advances time in the batch. Retain `ObservedIndices`
with each innovation so it can be mapped to the correct sensors.
[Example 57](../../../examples/57_sensor_dropout.pas) shows the increase
in uncertainty across a two-step outage.

For n state variables, m configured channels and d observed channels, scanning
the mask costs O(m). Selecting the reduced model requires O(d*n + d^2) extra
storage. The filter keeps the configuration, n means and an n by n covariance.
A batch adds O(n^2 + d^2) output per row. Changing a returned snapshot leaves
the filter and other rows intact. Copies of an individual result record share
managed fields under Pascal assignment rules.

Both models are time-invariant and linear-Gaussian. The multivariate model
also supports [fixed-interval smoothing](time-series.md#fixed-interval-kalman-smoothing).
Controls and parameter estimation remain open.

### Fixed-interval backward pass

The forward pass predicts before each row and applies the existing Joseph
correction to the observed channels. An empty mask leaves the prediction
intact. The final state needs no revision. At each earlier row k let
`(m, P)` be its filtered moments, `(a, B)` the prediction at k+1 and
`(u, V)` the already smoothed moments at k+1. With transition A, the
Rauch–Tung–Striebel recurrence is

```text
solve B J' = A P
smoothed mean       = m + J (u - a)
smoothed covariance = P + J (V - B) J'
```

One Cholesky factorization solves for every column of the transposed gain.
The implementation averages mirrored covariance entries to remove roundoff.
If B fails the positive-definiteness check, the query raises
`EStateSpaceError` and leaves the filter unchanged. A singular final
filtered covariance alone requires no solve.

The backward pass costs O(T n³) for T rows and n state variables. It
overwrites filtered rows with the smoothed trajectory and keeps T-1
predictions. The [preflight and measurements](../../../benchmarks/kalman-smoothing-2.22.md)
distinguish numeric history from actual heap use. The [reference generator](../../../tools/generate_kalman_smoothing_reference.py)
conditions the full trajectory on all selected readings in one rational
elimination. The [tests](../../../tests/TestKalmanSmoothing.pas) check
the smoothed covariance and the reduction from filtered covariance for
symmetry and minimum eigenvalue within 1e-11 on the two-state fixtures.

## Complexity, ownership, and errors

Allocating operations return independent arrays or typed matrices and do not
retain borrowed inputs. Stateful constructors snapshot coefficients or data.
Arrays are zero-indexed.

| Operation | Time | Additional working storage |
| --- | --- | --- |
| FFT | O(N log N) | O(N), or next power of two above `2N-1` for Bluestein |
| DCT-II/III (2.18.0) | O(N log N) | Nested length-N FFT payload plus 32N bytes |
| Wavelets (2.18.0) | O(MN) for M taps across all levels | 16N + 16M bytes |
| Direct / FFT convolution | O(NM) / O(L log L) | output / padded spectra |
| FFT batch | Sum of member FFT costs | independent output arrays |
| Overlap-add/save block | direct O(block*taps), FFT O(L log L) | output plus O(taps) retained state |
| Streaming FIR | O(block*taps) | O(taps) state plus output |
| Online statistics update/merge | O(1) | O(1) |
| PCA | typed compact SVD cost | centered matrix, factors, scores |
| Truncated PCA (n rows, p features, b = min(k+4,n−1,p)) | O(n p b + n b²) plus a p × b Jacobi SVD per iteration | O(n p + (n+p)b + b²) including centered data and scores |
| k-means++ | O(iterations*rows*features*clusters) | labels, centroids, distances |
| Hierarchical clustering | O(rows^3) portable baseline | O(rows^2) distances/state |
| Decision forest | data/tree/depth dependent | owned trees plus O(rows) bootstrap/OOB state |
| k-d query | average sublinear; O(rows) worst case | O(k + tree depth) |
| Scalar Kalman sample | O(1) | O(1) state |
| Multivariate Kalman sample | dense factor/solve cost | state and observation covariance workspaces |
| Masked prediction and correction | O(m + n^3 + n^2*d + n*d^2 + d^3) | O(n^2 + d^2) excluding inputs, configuration and retained diagnostics |

`EDSPError`, `EStreamingStatsError`, `EInferenceError`,
`ERandomStateError`, `EAnalysisError`, and `EStateSpaceError` identify invalid
parameters or numerical failures. No API on this page uses a service, foreign
binary, network, GUI, or hidden global state.

## Important open items

The stable boundary does not claim equiripple filters, Chebyshev Type II,
elliptic/Bessel IIR design, automatic filter-order selection, wavelet packets,
survival/factor analysis, robust covariance families, controlled state-space
models or fixed-lag smoothing. See the [capability inventory](../../reference/capabilities.md)
for the supported GLM families and opt-in parallel and SIMD kernels.
