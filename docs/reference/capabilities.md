# Capability inventory

The machine-readable source for this page is
[`capabilities.json`](capabilities.json).
Target qualifications and platform-specific limitations are defined by the
[support matrix](../project/support.md), not inferred from capability maturity.

| Family | Maturity | Scalar paths | Important limitations |
| --- | --- | --- | --- |
| [Log upper tails](../guides/domains/probability.md#report-log-probabilities) | Stable (2.30.0) | Double | Gamma and chi-squared only, finite scaled argument, bounded iteration |
| [Gamma and chi-squared survival](../guides/domains/probability.md#common-mistakes) | Stable | Double | Small-tail correction in 2.29.1. Explicit decimal rounding and underflow can still produce zero |
| Exact integer and rational arithmetic | Stable (2.17.0) | Scalar integers and reduced rationals | 131,072 bits per component, decimal and hexadecimal text, explicit binary64 conversion |
| Complex scalar arithmetic | Stable | Single and double complex; elementary principal functions are double only | Single complex exposes the arithmetic needed by typed kernels, not the double elementary-function catalogue |
| Special Functions III | Stable (2.16.0) | Double real | Positive gamma shapes, zeta above one, two real Lambert W branches, Bessel orders 0–32, and Airy functions and derivatives on `[-100, 120]` |
| Array vector kernels | Stable | Double real and complex | The 1.3 array facade is retained; typed matrices provide the new single paths |
| [Strided channel views](../guides/domains/algebra.md#read-interleaved-channels) | Stable (2.32.0) | Double | Read-only slices retain their backing allocation. Outputs must use separate storage |
| [Real vector transforms](../guides/domains/algebra.md#transform-real-vectors) | Stable (2.31.0) | Double | Finite contiguous inputs, checked domains and reusable output. Sine is limited to ±65,536 radians |
| Typed dense storage and views | Stable | Single/double real/complex | Dense row-major only; no broadcasting |
| [Multidimensional arrays](../guides/domains/algebra.md#calibrate-multidimensional-arrays) | Stable (2.26.0) | Double | Immutable, copying positive-step slices, trailing-axis broadcasting |
| [Multi-axis statistics](../guides/domains/algebra.md#reduce-multiple-axes) | Stable (2.29.0) | Double values | Sum, mean, population and sample variance and standard deviation on finite data |
| [Axis permutation](../guides/domains/algebra.md#reorder-array-axes) | Stable (2.28.0) | Double values | Complete axis order, contiguous output, bit-exact copies |
| [Array reductions](../guides/domains/algebra.md#reduce-one-array-axis) | Stable (2.27.0) | Double values, SizeInt indices | One axis, finite inputs, explicit sample or population divisor |
| Small 2x2 value arithmetic | Stable | Single/double real/complex | 2x2 only; batch iteration is explicit |
| Typed dense arithmetic | Stable | Single/double real/complex | Portable O(mkn) product with optional [AVX2](../guides/domains/portable-performance.md#opt-in-avx2-double-multiplication) or [Double SSE2](../guides/domains/portable-performance.md#opt-in-sse2-double-multiplication) |
| Pivoted LU and direct solve | Stable | Single/double real/complex | Square systems only; no least squares |
| Cholesky solve | Stable | Single/double real/complex | Positive-definite symmetric/Hermitian matrices only |
| Triangular solve variants | Stable | Single/double real/complex | Dense lower/upper, unit/non-unit, ordinary/transposed/conjugate-transposed |
| Householder QR least squares | Stable | Single/double real/complex | Tall/square, full-rank solve |
| Column-pivoted QR and rank-revealing solve | Stable | Single/double real/complex | Basic rank-deficient solution is not minimum norm |
| Compact SVD and minimum-norm solve | Stable | Single/double real/complex | Full compact deterministic Jacobi path; no truncated/randomized SVD |
| Symmetric/Hermitian and partial eigensystems | Stable | Single/double real/complex as applicable | Partial methods target largest magnitude only; no polynomial or interior-target eigensystems |
| Typed CSR/CSC and compact structured storage | Stable | Single/double real/complex | Immutable canonical storage; products may create mathematical fill; no hidden densification |
| Typed stored/matrix-free operators and preconditioners | Stable | Single/double real/complex | Four-scalar ordinary/adjoint and identity/diagonal/IC(0)/ILU(0) execution; caller supplies mathematical symmetry/definiteness |
| CG, MINRES, restarted GMRES, BiCGSTAB, and LSQR | Stable | Single/double real/complex | Every method executes for every scalar; square methods stop on true residual and LSQR on normal residual; LSQR is unpreconditioned in 1.9 |
| Reusable tridiagonal/band/sparse LU factors | Stable | Single/double real/complex | General band has no pivoting; sparse minimum-degree ordering is heuristic and fill dependent |
| Restarted partial Lanczos/Arnoldi | Stable | Single/double real/complex | Largest magnitude only; no shift-invert/interior or polynomial path |
| Interpolation and approximation | Stable | Double real | Includes natural/clamped/not-a-knot cubic splines; dense scattered methods target small data sets |
| Numerical/automatic differentiation | Stable | Double real/complex callback and forward dual | Forward mode only; complex-step requires an analytic callback |
| Adaptive integration, fitting, vector equations, polynomial roots, and ODEs | Stable | Double real plus complex root result | `SolveODE` remains explicit Dormand-Prince; sampling error values are estimates |
| Stiff initial-value ODE integration | Stable (v2.3.0) | Dense real-double explicit-form systems | Alexander SDIRK2; analytic, automatic, or finite-difference Jacobians; no mass matrices, DAEs, PDEs, or sparse stiff solves |
| Diagnostic nonlinear and linear optimisation | Stable | Double real | Detailed bounds/status/best iterate, warm starts, constrained/Pareto baselines, and two-phase dense LP |
| Bounded global optimization | Stable (v2.9.0) | Double real | Differential evolution and optional bounded coordinate polish; strict separate call budgets; heuristic, no global-optimality certificate or integer/nonlinear constraints |
| Dense convex QP and SOCP | Stable | Double real | Dense continuous models; SOCP needs a strictly feasible start; general certificates are not claimed |
| Shared iteration diagnostics | Stable | Result metadata | Algorithms expose only statuses applicable to their model |
| Explicit local random state | Stable | UInt64 state; single/double output | Reproducible simulation stream, not cryptographic; mutable instances require caller synchronization |
| Online and mergeable statistics | Stable | Double real | Constant retained state; moments through variance only |
| Applied DSP | Stable | Single/double real/complex | Batch/arbitrary/2-D transforms, direct/FFT/overlap convolution, spectra, Haar, and bounded FIR/biquad state |
| [Rational polyphase resampling](../guides/domains/engineering.md#filtered-sample-rate-conversion) | Stable (2.23.0) | Double real | Fixed rate, reduced factors up to 512. Batch includes delay and tail. Flush once per stream. |
| Stable SOS IIR filtering | Stable | Double real | Butterworth and Chebyshev Type I in four responses; prototype order 1–12; explicit streaming state and pole/response diagnostics |
| Reusable spectral plans | Stable | Double real and double complex | Fixed geometry; serial plans reject overlapping use; arbitrary FFT lengths use cached Bluestein workspace; STFT returns full spectra and pads both boundaries |
| Statistical inference and regression | Stable | Double real | Paired distribution APIs, estimation/tests/corrections, SVD OLS, and binary logistic with identifiability status |
| Canonical generalized linear models | Stable (v2.7.0, extended v2.12.0–v2.13.0) | Double real | Bernoulli logit and Poisson log; explicit design/intercept; finite information and convergence required; known offsets/Poisson exposure and integer frequency weights; no analytic weights, regularization or robust covariance |
| Partial least-squares regression | Stable (v2.8.0, extended v2.10.0) | Double real | One continuous response, dense complete rows, rank-limited PLS1, default random or supplied grouped validation; no multi-response, imputation, robust fitting or confidence intervals |
| Validation splits | Stable (v2.10.0, extended v2.11.0) | Integer row and group/class labels | Explicit, grouped, stratified, expanding or rolling train/validation rows; caller-ordered chronology, no duration-based or combined stratified-group builder |
| Typed data analysis | Stable | Double real dense | PCA, seeded clustering/splits/forests, fitted standardization, binary LDA, and exact low-dimensional KD tree |
| [Truncated PCA](../guides/domains/machine-learning.md#truncated-pca) | Stable | Double real dense | Opt-in leading components, training means and held-out transform. Insufficient rank or convergence failure raises an error. |
| Linear-Gaussian state space | Stable | Double real | Scalar and dense multivariate Kalman filtering and forecasting with complete readings |
| [Masked Kalman filtering](../guides/domains/time-series.md#missing-observations) | Stable (2.21.0) | Double real | Explicit masks for dense multivariate observations. No imputation or controls. |
| [Fixed-interval Kalman smoothing](../guides/domains/time-series.md#fixed-interval-kalman-smoothing) | Stable (2.22.0) | Double real | Complete or masked dense observations. Backward solves require positive definite predicted covariances. |
| Numerical interchange and inspection | Stable | Single/double real/complex and random state | Coordinate double/complex Matrix Market and four-scalar sparse binary; independent nonzero/per-axis dimension caps |
| Selected model persistence | Stable | Double real | Versioned spline/FIR/standardizer/scalar-Kalman adapters; not arbitrary model graphs |
| Bounded mathematical expressions | Stable | Double scalar/vector/dense matrix | Explicit resource limits and immutable bindings; no assignment, loops, I/O, process, network, or callbacks |
| Serial blocked dense multiplication | Stable | Single/double real/complex | Portable kernel is the oracle; deterministic serial dispatch only |
| Legacy `IMatrix` API | Stable compatibility | Double real | Nested storage and `Integer` dimensions |
| Error/gamma/beta functions | Stable | Double real | Domains and budgets are documented in MathBase |
| Bessel, elliptic, exponential-integral families | Stable | Double real | Bessel orders zero and one; bounded real elliptic, exponential-integral, hypergeometric, and Jacobi paths |
| Advanced sparse direct architectures | Unsupported | — | No multifrontal/supernodal, distributed, out-of-core, or GPU path |
| Advanced iterative variants | Unsupported | — | No block/flexible Krylov, algebraic multigrid, or parallel/SIMD sparse dispatch |
| Nonsymmetric, generalized, Hessenberg, and Schur spectral algebra | Stable | Double real and complex | Dense matrices; nonsymmetric eigenpairs use real input; no polynomial, shift-invert, or interior-target path |
| [DCT and wavelet plans](../guides/domains/applied-numerics.md#cosine-and-wavelet-transforms) | Stable (2.18.0) | Double real | DCT-II/III for positive lengths. Periodic Haar, Db2, Db4 and Db8 require divisibility by 2 at each level |
| Additional DSP designs and wavelets | Unsupported | — | Equiripple, Chebyshev II, elliptic and Bessel IIR design, wavelet packets and biorthogonal filters |
| Conditional statistics and data science | Unsupported | — | Survival/factor analysis, robust covariance, multinomial and additional count families, boosting, and broader forecasting were not activated |
| [FIR design and response in hertz](../guides/domains/engineering.md#fir-design-and-response-in-hertz) | Stable (2.25.0) | Double real taps, complex response | Odd low-pass designs of 3–16,385 taps. Response samples do not bound a continuous band. |
| [Streaming DSP checkpoints](../guides/domains/interchange.md#streaming-dsp-checkpoints) | Stable (2.24.0) | Double real | SOS and fixed-ratio resampling only. The caller owns the recording cursor and output commits. |
| GLM/PLS prediction persistence | Stable | Double real | Explicit indexed columns and input conventions; prediction parameters only |
| General model/decomposition persistence | Unsupported | — | Selected adapters are stable; decomposition, forest, graph, and multivariate-state persistence remain open |
| Opt-in parallel dense multiplication | Stable | Single/double real/complex | Caller-chosen 1–64 workers, bitwise equal to the serial blocked kernel; multiplication only |
| General automatic parallel/SIMD dispatch | Unsupported | — | No thread pool, global parallel setting, or vector-intrinsic API |

[Example 58](../../examples/58_historical_trajectory.pas) shows how a later
position reading revises earlier estimates. The [integrated benchmarks](../../benchmarks/kalman-smoothing-2.22.md)
compare filtering and smoothing time, allocation calls and peak heap.

[Example 57](../../examples/57_sensor_dropout.pas) tracks a two-step
sensor outage. The [measurements](../../benchmarks/masked-kalman-2.21.md)
show how retaining every batch diagnostic affects heap use.

[Example 56](../../examples/56_truncated_pca.pas) uses the [2.20.0 API](api/reference-2.20.0.md)
to reconstruct a held-out sensor batch. The [integrated benchmarks](../../benchmarks/truncated-pca-2.20.md#integrated-library-results)
compare the public fit with full PCA on Linux and Win64.

Version 2.19.0 adds an opt-in kernel for existing dense calls and keeps the
[API](api/reference-2.19.0.md) unchanged. For the 2.18.0 transforms see the
[compression example](../../examples/55_wavelet_dct_compression.pas).

Version 2.17.0 added exact integer
and rational arithmetic. The library retains opt-in parallel dense multiplication
for all four scalar kinds with bitwise agreement with the serial blocked
kernel. [Caller-owned worker teams](../guides/domains/portable-performance.md#reuse-workers-for-double-products) support Double products only. [Repeated Double solves](../guides/domains/dense-linear-algebra.md#solve-repeated-systems) use direct indexing on Linux x86-64 and Win64 when contiguous storage is available. Qualification status is recorded in the
[release report](../releases/2.35.0/qualification.md). It retains
GLM/PLS prediction persistence, frequency-weighted offset/exposure GLMs, grouped and chronological validation,
PLS1 regression, stable SOS IIR filtering and reusable spectral processing.
Sparse direct solving now includes a
reusable minimum-degree symbolic analysis and sparse numeric LU. The
[MathBase guide](../guides/domains/math-base.md)
documents Bessel J/Y and modified I/K at orders zero and one, Legendre
elliptic integrals K/E/F/Pi, real exponential integrals Ei/E1, bounded real
Gauss 2F1, and real Jacobi sn/cn/dn. These paths use real double precision
with documented domains and convergence limits; elliptic principal values,
amplitudes outside the principal interval, analytic continuation, and complex
special-function branches remain unsupported.

The [dense linear algebra guide](../guides/domains/dense-linear-algebra.md)
documents real and complex Hessenberg reductions and Schur factorizations,
real-input nonsymmetric eigenpairs with complex right eigenvectors, and real
and complex generalized matrix-pencil factors and eigenpairs. These are dense
double-precision paths with bounded convergence diagnostics.

Unsupported entries are not counted in the 1.9.4 numerical-evidence audit. The
[closed 1.10.0 capability manifest](../releases/1.10.0/capability-manifest.md) defers
every unsupported family explicitly beyond 2.0 and is enforced by
`tools/check_convergence.py`; no capability question remains open. The
[dense solver-selection guide](../guides/domains/dense-linear-algebra.md#choose-a-dense-solver)
and [sparse solver-selection guide](../guides/domains/sparse-linear-algebra.md#choose-an-iterative-solver)
name the stable linear-algebra boundaries. The
[applied numerics guide](../guides/domains/applied-numerics.md) covers the other mature workflows.
