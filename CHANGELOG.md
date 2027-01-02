# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## Unreleased

## [2.35.0] - Release candidate

### Changed

- Accelerate substitution in dense Double LU and Cholesky solves on Linux
  x86-64 and Win64. Keep the same scalar order, diagnostics and fresh results.
  [Example 69](examples/69_repeated_solves.pas) reuses a factor for changing
  loads. See the [measured costs](benchmarks/repeated-solves-2.35.md).

## [2.34.0] - 2027-01-02

### Added

- Reuse a caller-owned [`TDenseDoubleTeam`](docs/guides/domains/portable-performance.md#reuse-workers-for-double-products)
  across synchronous Double matrix products. `Cancel` requests a cooperative
  stop. Existing multiplication calls and build defaults are unchanged.
- [Example 68](examples/68_reuse_workers.pas) applies gains to eight batches
  with one team. See [whole-batch timings](benchmarks/worker-batches-2.34.md)
  for the cost of starting and closing a team.

## [2.33.0] - 2027-01-01

### Added

- Rebuild with `-dMFP_DENSE_AVX2` for [four-column Double matrix products](docs/guides/domains/portable-performance.md#opt-in-avx2-double-multiplication)
  on Linux x86-64 and Win64. The library checks CPU and operating system
  support and falls back to SSE2 or Pascal. The default remains portable.

### Changed

- The large FFT benchmark uses the spectral timer to distinguish short
  batches on Windows. The FFT implementation and accuracy limits are unchanged.

## [2.32.0] - 2027-01-01

### Added

- `TRealVectorView` selects [interleaved channels and strided slices](docs/guides/domains/algebra.md#read-interleaved-channels)
  without copying samples. Compute a sum, mean or Euclidean norm directly,
  scale into a separate buffer or take an independent snapshot.
  [Example 67](examples/67_strided_channels.pas) reads the middle channel of
  a three-sensor recording.

## [2.31.0] - 2027-01-01

### Added

- `TVectorKit` gains `Sin`, `Exp`, `Ln`, `Sqrt` and their `Into` procedures
  for [real vectors](docs/guides/domains/algebra.md#transform-real-vectors).
  [Example 66](examples/66_vector_transforms.pas) keeps the last valid
  log-power report when a new reading is zero.

### Changed

- Real `AxpyInto` checks paired inputs in a single scan on Linux x86-64
  and Win64, preserving the existing order of validation errors.

## [2.30.0] - 2027-01-01

### Added

- `TProbabilityKit.GammaLogSurvival` and `ChiSquaredLogSurvival` compute
  natural log probabilities directly. [Example 7](examples/07_probability.pas)
  distinguishes two tests whose ordinary p-values both underflow to zero.

## [2.29.1] - 2027-01-01

### Fixed

- `TProbabilityKit.GammaSurvival` and `ChiSquaredSurvival` retain small
  upper-tail probabilities when the CDF rounds to one. This also corrects
  zero p-values from `TInferenceKit.ChiSquareContingency` on strongly
  associated tables. [Example 7](examples/07_probability.pas) shows how
  to report a small p-value without rounding it to zero.

## [2.29.0] - 2026-12-31

### Added

- Reduce several axes of a `TDoubleNDArray` in one call. Sum, mean,
  population and sample variance, and both standard deviations accept
  a list of axes. Use `KeepDims` to broadcast the result.
  [Example 65](examples/65_channel_statistics.pas) computes a baseline
  and spread per channel across all trials and samples.

## [2.28.0] - 2026-12-31

### Added

- Reorder the axes of a `TDoubleNDArray` with `PermuteAxes`. Each output
  axis selects an input axis. The operation preserves all Double bits.
  [Example 64](examples/64_reorder_trials.pas) converts channel-first
  recordings into trial matrices and shows why reshaping alone changes
  the trial mean.

## [2.27.0] - 2026-12-31

### Added

- Reduce one axis of a `TDoubleNDArray` with sums, means, extrema,
  first-index queries and population or sample statistics. Retain the
  axis for broadcasting as in [Example 63](examples/63_center_trials.pas).

## [2.26.0] - 2026-12-31

### Added

- Calibrate multidimensional Double arrays using `TDoubleNDArray` in
  `AlgebraLib.NDArrays`. Slice and reshape data, broadcast offsets and
  gains, and convert one trial to a dense matrix. See
  [Example 62](examples/62_array_calibration.pas).

## [2.25.0] - 2026-12-30

### Added

- Design a windowed low-pass FIR filter with `TDSPKit.DesignFIRLowPassHz`.
  Choose an exact odd tap count and read the delay in samples. Inspect the complex response of
  real FIR taps at selected frequencies with `TDSPKit.EvaluateFIRResponse`.
  See [Example 61](examples/61_fir_response.pas).

## [2.24.0] - 2026-12-30

### Added

- Resume a streaming SOS filter and a polyphase resampler after a process
  restart. Save both stages with the optional `InterchangeLib.Models`
  adapters, then process only unread inputs. See
  [Example 60](examples/60_streaming_dsp_checkpoints.pas).
- Export and restore detached resampler state in `EngineeringLib.DSP`
  without a serialization dependency.

## [2.23.0] - 2026-12-29

### Added

- Convert uniformly sampled Double data with anti-alias filtering using
  `TDSPKit.ResamplePolyphase` or `TPolyphaseResampler`. Preview output
  counts and delay, process uneven blocks and flush the final tail.
  See [Example 59](examples/59_polyphase_resampling.pas). Existing
  interpolation helpers retain their endpoint behavior.

## [2.22.0] - 2026-12-29

### Added

- Use `TMultivariateKalmanFilter.Smooth` or `SmoothMasked` to refine
  historical state estimates and covariances with later readings in the
  same interval. Both queries preserve the live filter. Call
  `SmoothingHistoryBytes` to estimate numeric storage before allocation. See the
  [historical trajectory example](examples/58_historical_trajectory.pas).

## [2.21.0] - 2026-12-24

### Added

- Use `TMultivariateKalmanFilter.UpdateMasked` to correct a state with
  selected sensors. The filter preserves correlations between observed
  channels and reports innovations in ascending channel order.
- Use `ProcessMasked` to predict before each row, including complete
  outages. The batch returns independent snapshots and rolls back if
  any row fails. See the [sensor-dropout example](examples/57_sensor_dropout.pas).

### Fixed

- Reject nonfinite innovation, posterior and likelihood results in the
  shared multivariate correction with `EStateSpaceError`.

## [2.20.0] - 2026-12-23

### Added

- Fit a few leading components of a dense Double matrix with
  `TAnalysisKit.FitTruncatedPCA`. The result includes training scores,
  sample variances, explained fractions, residuals and reconstruction error.
- Project new rows using the stored training means and components with
  `TransformTruncatedPCA`. See the [sensor example](examples/56_truncated_pca.pas).
- Handle insufficient numerical rank and convergence failures explicitly.
  The [work limit and guidance](docs/guides/domains/machine-learning.md#truncated-pca)
  apply only to the new calls. Existing PCA methods retain their behaviour.

## [2.19.0] - 2026-12-19

### Added

- Enable optional SSE2 for contiguous Double products on Windows and Linux
  x86-64 with `-dMFP_DENSE_SSE2`. The blocked, automatic and parallel paths
  share compensated two-column arithmetic with a scalar tail.
- Added runtime CPU detection, [fallback rules](docs/project/support.md),
  bitwise checks, isolated mutation tests and [integrated timings](benchmarks/simd-2.19.md).
  Existing calls and default builds need no changes.

## [2.18.0] - 2026-12-18

### Added

- Added reusable real-double DCT-II and DCT-III plans for any positive
  length, with orthonormal and unnormalized scaling.
- Added periodic multilevel Haar, Db2, Db4 and Db8 analysis and synthesis
  with selectable depth and explicit coefficient offsets.
- Added [a compression example](examples/55_wavelet_dct_compression.pas)
  comparing five transforms at the same coefficient count. Both new plans
  support in-place calls with preallocated output and zero warm allocations.

## [2.17.0] - 2026-11-28

### Added

- Added native exact signed integers and reduced rationals with checked
  arithmetic, comparison, and decimal and hexadecimal text conversion.
- Added exact `Int64` and binary64 input conversions and checked output
  conversions. Binary64 outputs round to nearest, with ties to even.
- Added exact factorial and combination helpers and an example that computes
  a reduced sampling probability beyond the fixed-width calculation.

### Compatibility

- Existing fixed-width combinatorics entry points retain their behavior.
  The exact arithmetic unit uses only the Free Pascal standard units.

## [2.16.0] - 2026-11-25

### Added

- Added real-double digamma and polygamma, convergent real Riemann zeta,
  both real Lambert W branches, integer-order Bessel J/Y and modified I/K,
  and Airy Ai/Bi with their first derivatives.
- Added independent high-precision reference fixtures and a circular-membrane
  example that computes and checks the first positive J2 zero.

### Compatibility

- The new scalar calls are additive. The existing order-zero and order-one
  Bessel entry points retain their domains and behavior. The implementation
  uses Free Pascal and its standard units.

## [2.15.0] - 2026-11-04

### Added

- Added opt-in `MultiplyParallelInto` for single, double, single-complex and complex dense matrices. Callers choose 1–64 workers, the calling thread computes one row partition, and results are bitwise identical to `MultiplyBlockedInto` with the same block size.
- Added `EffectiveMultiplyWorkers` and `DenseThreadingAvailable`. Small, single-row and empty products, and Unix programs without `cthreads`, run on one worker without starting threads.
- Added a large-product evidence gate that reports speedup, scaling efficiency, peak memory and accuracy on named shapes. Also added canonical serial and four-worker benchmark rows, a parallel multiplication example, and tests for views, aliasing, concurrent callers, rounding inheritance and worker exception propagation.

### Compatibility

- Existing multiply, blocked and automatic calls keep their dispatch and results; no ordinary call starts threads. Workers copy the caller's x87/MXCSR control state without changing RTL process defaults, and worker exceptions are re-raised in the caller as `EMathError` arithmetic faults (the same subclass on Windows; on Linux FPC may classify an overflow differently on the calling thread). LU, Cholesky and FFT remain serial.

## [2.14.0] - 2026-10-22

### Added

- Added owned GLM and PLS prediction records and projection from fitted models, keeping prediction independent of persistence.
- Added versioned GLM and PLS save/load adapters with explicit family, link, intercept, preprocessing and column-order conventions, checked sizes, finite values and CRC32 integrity.
- Added an artifact-only consumer, scaled PLS and weighted offset/exposure GLM workflows, malformed-artifact tests and fixed compatibility fixtures for existing model formats.

### Compatibility

- Existing fit-result prediction APIs and model envelope version 1 remain available. Legacy model kind codes and bytes are preserved. Artifacts contain prediction parameters; training diagnostics and general object graphs are outside this format.

## [2.13.0] - 2026-10-22

### Added

- Added nonnegative integer GLM frequency weights, including offset/exposure fits, without expanding the replicated dataset.
- Added checked observation totals, frequency-based information, deviance, null deviance, Pearson statistics and degrees of freedom, plus explicit positive-weight diagnostic row mapping.
- Added replicated-data tests for both families, zero-weight rank/separation and count overflow, and a repeated-observation workflow.

### Compatibility

- Nil weights preserve unit-weight behavior. Frequency weights are training inputs and are not required for prediction; fractional, analytic and survey weights remain outside the contract.

## [2.12.0] - 2026-10-22

### Added

- Added known additive offsets for Bernoulli-logit and Poisson-log GLMs, and positive Poisson exposure through its logarithm.
- Added explicit new-row prediction inputs and fitted input-kind flags, offset-aware null deviance and analytic count-rate and logistic fixtures.
- Added a count-rate workflow explaining expected counts versus rates and required deployment exposure.

### Compatibility

- Existing unadjusted calls and independent GLM fixtures remain available. Simultaneous offset/exposure is allowed; no training inputs are retained or reused for prediction.

## [2.11.0] - 2026-10-22

### Added

- Added expanding-window and fixed-width rolling-window validation splits
  with explicit training sizes, horizons, steps and row gaps.
- Added a deterministic future-holdout PLS workflow and hand-enumerated tests
  for chronology, overlapping horizons, omitted partial windows and failures.

### Compatibility

- Existing seeded split and PLS paths remain available. Chronological builders
  use caller row order and no random state; gaps measure rows, not durations.

## [2.10.0] - 2026-10-22

### Added

- Added explicit, grouped and stratified validation splits and a PLS fit overload for caller-supplied training/validation rows.
- Added pooled and per-split PLS diagnostics and a grouped outer-test comparison with ordinary least squares.

## [2.9.0] - 2026-10-21

### Added

- Added bounded real-double global minimization with DE/rand/1/bin, deferred
  population updates, deterministic local seed or explicit random state,
  strict evaluation budgets, and best-so-far termination diagnostics.
- Added optional bounded coordinate polishing with a separate evaluation
  budget, pre-polish result, and independent termination status.
- Added independent analytic multimodal tests, adversarial range and ownership
  checks, a runnable replay example, and algorithm-selection guidance.

### Documentation

- Updated the API, capabilities, evidence, package metadata, roadmap, examples,
  and versioned documentation for Optimization II. Heuristic outcomes do not
  certify global optimality.

## [2.8.0] - 2026-10-14

### Added

- Added dense real-double PLS1 regression for correlated predictors, with
  predictor scaling, rank-aware component limits, deterministic cross-validated
  RMSE selection, original-unit coefficients, and prediction.
- Added high-precision Decimal fit/CV references, analytic and adversarial
  tests, a runnable correlated-predictor example, and model-selection guidance.

### Documentation

- Updated the current API, capability inventory, examples, package metadata,
  release roadmap, and versioned documentation for Data Analysis II.

## [2.7.0] - 2026-10-14

### Added

- Added real-double Bernoulli logistic and Poisson generalized linear models
  with canonical links, scaled pivoted-QR IRLS, deviance backtracking, and
  explicit convergence, separation, boundary, rank and conditioning results.
- Added final-information standard errors, fitted means, response/deviance
  residuals, null deviance, Pearson diagnostics, and validated prediction.
- Added independent 90-digit reference fixtures, analytic/adversarial tests,
  a complete GLM example, model-selection guidance and current API evidence.

### Documentation

- Updated the capability inventory, statistics and task guides, support and
  security policy, versioned API/docs, package metadata and release roadmap.

## [2.6.0] - 2026-10-13

### Added

- Added stable Butterworth and Chebyshev Type I SOS IIR design for low-pass,
  high-pass, band-pass, and band-stop responses, with complex frequency
  response and pole-stability diagnostics.
- Added a snapshot-owning streaming SOS filter with explicit state save and
  restore, atomic block processing, and a deterministic multi-block example.
- Added independent high-precision coefficient and response fixtures,
  numerical evidence, and updated API, task, and applied-numerics guidance.

## [2.5.1] - 2026-10-12

### Documentation

- Clarified the current 2.5.1 documentation release and retained 2.5.0 as the
  unchanged API and technical qualification baseline.
- Updated the release roadmap with bounded plans for 2.6.0, 2.7.0, 2.8.0,
  2.9.0, and the 3.0.0 compatibility gate.
- Preserved the v2.5.0 documentation site in release history and corrected
  current release links, package metadata, and documentation inventory.
- Carried forward the unchanged stable-family numerical-evidence catalogue
  from 2.5.0 with the 2.5.1 inventory identifier and provenance recorded.
- Carried forward the 2.5.0 benchmark contract for qualification, without
  adding a new performance claim.

## [2.5.0] - 2026-10-12

### Added

- Added reusable radix-2 and Bluestein FFT plans with prepared execution,
  normalization options, and workspace diagnostics.
- Added padded STFT analysis and weighted overlap-add synthesis plans for
  complete-signal reconstruction and conjugate-pair editing.
- Added a deterministic spectral reconstruction example and checked
  numerical, allocation, workspace, and performance evidence.

## [2.4.0] - 2026-10-08

### Added

- Added reusable symbolic analysis and deterministic minimum-degree ordering
  for sparse LU. Numeric factors can be reused across right-hand sides, and
  analyses can be reused for changed values on the same sparse pattern.

## [2.3.2] - 2026-10-03

### Documentation

- Added a concise, release-specific account of mathlib-fp's current scope
  boundaries to the Pascal numerical-library comparison, with a link to the
  capability inventory and respectful context for other projects.
- Carried forward the unchanged numerical-evidence catalogue from 2.3.1 and
  recorded its provenance.
- Preserved the v2.3.1 versioned documentation site as it moves into the
  historical release set.

## [2.3.1] - 2026-10-03

### Documentation

- Expanded and refreshed the Pascal numerical-library comparison, adding
  machine-learning and arbitrary-precision projects and describing each
  library's strengths, compiler support, and licensing in neutral terms.
- Replaced the comparison's gap-and-roadmap list with release-specific
  capability references.
- Preserved the v2.3.0 versioned documentation build as it moves into the
  historical release set.
- Carried forward the unchanged 2.3.0 numerical-evidence catalogue with its
  provenance recorded.

## [2.3.0] - 2026-10-03

### Added

- Added adaptive stiff initial-value integration with Alexander's two-stage
  SDIRK method, analytic/automatic/finite-difference Jacobians, globally damped
  Newton iterations, work diagnostics, cubic-Hermite dense output, and
  directional events.

## [2.2.0] - 2026-09-27

### Added

- Began the 2.1 special-functions line with bounded real `Double` Bessel
  J0/J1/Y0/Y1 functions, an independent decimal reference corpus, tests,
  documentation, a Lazarus package path, and a runnable example.
- Added bounded real `Double` modified Bessel I0/I1/K0/K1 functions with
  independent decimal references, tests, documentation, and a runnable example.
- Added bounded real Legendre complete and incomplete elliptic integrals of
  the first and second kinds, Carlson RF/RD evaluation, quadrature references,
  tests, documentation, and a runnable example.
- Added bounded real exponential integrals Ei and E1 with explicit real-axis
  domains and pole behavior, independent references, tests, documentation, and
  a runnable example.
- Added bounded real Gauss hypergeometric 2F1 with a convergent-series domain,
  explicit convergence failure behavior, independent references, tests,
  documentation, and a runnable example.
- Added bounded real Jacobi elliptic sn/cn/dn functions with parameter and
  endpoint conventions, Carlson-integral inversion, independent references,
  tests, documentation, and a runnable example.
- Added the 2.2 real-double nonsymmetric eigenvalue and right-eigenvector
  factorization with stable real-part/magnitude ordering, normalized residuals,
  and bounded Schur convergence diagnostics.
- Added real and complex generalized matrix-pencil Schur factors, homogeneous
  `(alpha,beta)` eigenvalues, right eigenvectors, and residual diagnostics,
  including infinite eigenvalues when `B` is singular.
- Added a complex Schur factorization with unitary Schur vectors and a bounded
  shifted-QR iteration.

## [2.0.0] - 2026-09-21

### Changed

- Promoted the frozen 1.10.0 API and documentation evidence to the published
  2.0.0 stable release. No new public API, numerical implementation,
  default, tolerance, warning, or package-surface change is introduced.
- Added versioned 2.0 API evidence, migration material, and clean-archive
  qualification evidence for the published stable release.

- Reorganised maintained documentation into Start, Guides, Reference, Project,
  and version-owned Releases sections, with compatibility redirects for former
  user-guide URLs. This is a documentation discoverability milestone only; it
  does not change the public API or numerical behaviour.

## [1.10.0] - 2026-08-19

### Added

- Added `TVector2D.Rotate(const Angle: Double): TVector2D` to
  `GeometryLib.Geometry` as an allocation-free value operation. `Angle` is in
  radians; positive angles rotate counter-clockwise about the origin; the
  source vector is not modified. `Rotate(Pi / 2)` agrees with `Perpendicular`
  and `Rotate(-a)` inverts `Rotate(a)` within a ~1e-15 relative tolerance on
  the tested ordinary and extreme finite ranges; no universal relative bound
  is claimed for every finite or denormal `Double`; the zero vector rotates
  to the exact zero vector; non-finite angles or components follow the
  documented IEEE-754 convention.
- Implemented the closed [1.10.0 capability
  manifest](docs/releases/1.10.0/capability-manifest.md) in full. The closed
  deprecation-marking decision is no-deprecation: no declaration is
  deprecated, removed, or moved, and full 1.x source compatibility is
  retained.

### Documentation

- Documented the `TVector2D.Rotate` contract in the
  [GeometryLib reference](docs/guides/domains/geometry.md) and extended the runnable
  [geometry example](examples/12_geometry.pas) with a rotation workflow whose
  output is now checked by the example-output gate.
- Credit [rchastain2](https://github.com/rchastain2) for proposing
  `TVector2D.Rotate` and providing the original example in issue #18.
- Regenerated the [API reference](docs/releases/1.9.0/api-reference.md) and snapshot to
  record the single `TVector2D.Rotate` addition, and recorded the now-decided
  2-D rotation contract in the 2.0-candidate decision and diff.
- Published the [1.10.0 release notes](docs/releases/1.10.0/release-notes.md).

## [1.9.9] - 2026-08-17

### Added

- Published the closed 1.10.0 capability manifest: `TVector2D.Rotate` is
  declared for 1.10.0 with a complete behavior contract, test plan,
  documentation plan, and compatibility impact; the deprecation-marking
  decision closes as no-deprecation; every other proposal is explicitly
  deferred beyond 2.0 with a recorded reason.
- Added an offline convergence checker that validates the manifest against the
  roadmap, the 1.9.3 API decision, the 1.9.7 migration rehearsal, the frozen
  1.9 API snapshot, and the capability inventory, and fails when any API
  design question remains open.
- Published the final 1.9.9 candidate API snapshot and exact diff from 1.9.0,
  separating compatibility-preserving corrections (none), 2.0 documentation
  changes, and packaging changes (none).

### Governance

- Completed the algorithm/fixture provenance and licence audit covering every
  stable `src/` unit, the 2.x maintenance policy, support policy, deprecation
  policy, contribution gate for new domains, and the security support window.

### Validation

- Integrated the convergence gate into ordinary CI, clean-archive release
  qualification, and the release checklist.

### Documentation

- Published the capability manifest, final snapshot and diff, provenance
  audit, governance policies, release notes, PR notes, and qualification
  record for 1.9.9.

## [1.9.8] - 2026-08-16

### Added

- Added three maintained multi-domain end-to-end workflows: a sensor pipeline
  (DSP + statistics + time-series), a numerical modelling and optimisation
  workflow (fitting + interpolation + solve + bounded optimisation), and a
  reproducible probability/finance analysis workflow (seeded sampling +
  inference + NPV/IRR). Each loads or seeds local data, validates it,
  transforms, fits or solves, runs a diagnostic path, and exports a
  deterministic report.
- Added an offline workflow-qualification contract and checker that validates
  the machine-readable manifest, compiles and runs every workflow with
  FPC 3.2.2 from an isolated work directory, verifies success markers,
  diagnostics, numerical bounds, exported artifacts, and byte-identical
  repeatability, and records the exact compiler/platform that ran.

### Validation

- Integrated the workflow checker into ordinary CI and clean-archive release
  qualification so representative workflows are reproduced from published
  instructions without network access, foreign runtimes, licence keys, or
  repository-local configuration.

### Documentation

- Published the workflow guide, release notes, PR notes, qualification record,
  and updated support/capability/release identity for 1.9.8.

## [1.9.7] - 2026-08-12

### Added

- Added independent supported-1.x and candidate-2.0 consumer projects that
  compile and assert construction, ordinary results, diagnostic failure,
  ownership/copying, indexing, precision, defaults, and interpretation across
  all 13 documented domains.
- Added an offline migration-rehearsal contract and checker covering direct FPC
  use, the Lazarus package boundary, expected warnings/source edits, and
  generated host-specific results.
- Published conservative NumLib and LMath/DMath conceptual mappings with
  explicit storage, indexing, ownership, diagnostic, precision, licensing, and
  unsupported-compatibility differences.

### Compatibility

- Retained `TPressureKit`, `EPressureError`, `TVelocityKit`, and
  `EVelocityError` in their existing units after executable source/package
  rehearsal confirmed exact identity and no hidden dependency. No deprecation,
  warning, package move, or removal runway is introduced.

### Documentation

- Published the migration decision list, side-by-side source edits, package
  evidence, release notes, PR notes, and qualification record for 1.9.7.

## [1.9.6] - 2026-08-11

### Validation

- Added a native Pascal ABI, endian, locale, numerical, and exact binary-format
  probe plus an offline validator for tiered target evidence and stable-source/
  package dependency assumptions.
- Release qualification now verifies source-archive SHA-256 and exact clean
  extraction, rejects repository/compiler artifacts, extracts and rechecks the
  offline documentation ZIP, and retains target-specific portability results.
- Primary checks run on each change and complete Linux/Windows archive
  qualification runs weekly and for exact candidates/releases; Windows i386
  has a bounded secondary profile rather than inferred primary coverage.
- Clean archive workflows block new outbound connections after toolchain
  installation and restore runner networking before evidence publication.

### Documentation

- Published compiler, OS/CPU, pointer/scalar ABI, evidence dates/refs, exact
  checks, platform-assumption audit outcomes, offline installation steps, and
  visible unqualified-target limits in machine-readable and human-readable
  v1.9.6 evidence.

## [1.9.5] - 2026-08-11

### Performance

- Reused the tested native radix-2 FFT kernel inside applied DSP transforms,
  removing repeated per-butterfly trigonometric evaluation while retaining a
  readable portable fallback and the existing public contract.
- Added representative cold and warmed benchmark rows for dense, sparse,
  iterative, DSP, modelling, statistics, and data-analysis workloads at small
  and large scales.

### Validation

- Added exact allocation, retained-state, dense-shape, complexity, and checksum
  gates plus advisory same-run and host-matched prior timing comparisons.
- Integrated the checked performance evidence into offline release
  qualification; variable-runner wall-clock movements request review instead
  of creating false hard failures.

### Documentation

- Published the benchmark conditions, scalar kinds, dimensions, setup rules,
  tolerances, compiler flags, host metadata, claim mappings, and limitations in
  machine-readable and human-readable v1.9.5 evidence.

## [1.9.4] - 2026-08-10

### Documentation

- Published a machine-readable numerical-evidence catalogue for every stable
  capability family, with bounded domains, edge cases, evidence categories,
  budgets, test links, and reproducible reference provenance.
- Added a human-readable evidence report that distinguishes exact properties,
  reference comparisons, residual/reconstruction checks, and feasibility
  diagnostics without claiming universal numerical proofs.

### Validation

- Added offline catalogue validation to reject missing or malformed coverage,
  invalid numerical budgets, absent cited sources/tests, and inconsistent
  high-risk fault-injection records.
- Added isolated compile-and-test mutation checks for scalar special functions,
  typed dense direct solving, and Bluestein DSP transforms; each sampled fault
  must be detected by FPCUnit.

## [1.9.3] - 2026-08-04

### Documentation

- Completed the proposed 2.0 API decision by classifying every exact 1.9
  declaration, publishing a 13-domain common-path map, and resolving shared
  naming, shape, ownership, error, tolerance, outcome, RNG, callback, and
  thread-safety conventions.
- Gave every compatibility declaration a named typed replacement with semantic
  differences or an explicit retain decision, and published an exact empty
  source/behavior/warning/packaging diff separate from documentary defaults.
- Reviewed all 21 plain compiler aliases for identical behavior, defaults,
  ownership, exception identity, and numerical results. Retained 17 aliases
  and routed the four pressure/velocity facade and error aliases to 1.9.7
  migration and package-boundary confirmation without deprecating them.
- Routed ergonomic 2-D and 3-D vector rotation to focused 1.10.0 design work
  without adding an unreviewed patch-release declaration.

### Validation

- Added exact decision, selector/overload, generic-owner, domain/unit,
  alias-review, compatibility, common-example, convention, and proposed-diff
  checks to the release qualification suite.
- Regenerated the exhaustive 2,880-row API reference with five-way
  classifications and compatibility decision/note columns while preserving all
  frozen 1.9 interface hashes.

## [1.9.2] - 2026-08-02

### Documentation

- Added a double-real beginner guide, task-oriented recipe index, and explicit
  beginner-to-advanced routes for every stable domain without changing the
  frozen 1.9 public API.
- Added searchable routes for dense and sparse solves, descriptive and
  streaming statistics, probability, interpolation and fitting,
  optimisation, FFT and filtering, time series, finance, geometry, and unit
  conversion.

### Validation

- Made each beginner recipe's code and claimed output part of the clean-
  archive documentation checks, including all 13 domain routes, generated
  problem-oriented search results, local links, release identity, and exact
  public declarations.
- Made checked-heap qualification capture heaptrc in an explicit cross-platform
  log, reject missing or nonzero summaries numerically, and preserve evidence
  artifacts even when a qualification job fails.

## [1.9.1] - 2026-08-02

### Fixed

- Replaced seeded bootstrap's private low-bit LCG/modulo sampling with the
  shared explicit-state generator's unbiased bounded-index path. Eight-element
  samples no longer collapse every resample to the same mean; a permanent
  regression covers varying resamples, non-degenerate confidence bounds,
  deterministic replay, and unchanged global random state.

### Documentation

- Added release-identified versioned static documentation, preservation of the
  tagged 1.9.0 site, and a deterministic offline HTML ZIP plus SHA-256 file.
- Made every output-producing runnable documentation program verify its
  claimed output, and added checked statuses/final markers for the release-
  facing dense, sparse, and migration examples.
- Added a focused feedback route for installation time, type choice,
  conversions, unexpected errors/statuses, selection guidance, and migration.

### Validation

- Added clean-archive qualification automation for normal, optimised,
  checked/heap-traced, examples, documentation, Lazarus package, quick-start,
  and benchmark gates, while preserving the exact 1.9 public API snapshot.
- Recorded the release evidence and unchanged limitations in
  `docs/releases/1.9.1/qualification.md`.

## [1.9.0] - 2026-08-01

### Added

- Immutable validated CSR/CSC and diagonal/tridiagonal/band storage for
  single/double real and complex values, deterministic triplet construction,
  sparse arithmetic/products, and explicit dense conversions.
- Typed retained/delegated linear operators and identity, diagonal, IC(0), and
  ILU(0) preconditioners with documented ownership and reentrancy.
- CG, MINRES, restarted GMRES, BiCGSTAB, and LSQR with shared options,
  true-residual diagnostics, cancellation/progress, breakdown reasons, and
  reusable scalar-specific workspaces.
- Reusable pivoted tridiagonal/no-pivot band factors and an explicit
  natural-order sparse LU baseline with multiple RHS and fill diagnostics.
- Deterministic restarted largest-magnitude Lanczos and Arnoldi with
  independently checked residuals.
- Matrix Market coordinate double-real/double-complex sparse exchange and
  versioned checksummed four-scalar sparse binary interchange.
- End-to-end sparse and candidate-2.0 migration examples, a classified
  machine-readable public-API snapshot, declaration/default documentation
  checks, capability records, and large no-densification benchmarks.

### Validation

- Added dense-oracle, canonical/malformed interchange, status/breakdown,
  factor/preconditioner/workspace reuse, in-place alias, concurrent immutable
  reuse, and 20,000-dimensional no-densification fixtures.
- Corrected matrix-free shape validation to bound vector axes independently,
  preserving large linear-storage workloads on Win32 without weakening
  invalid-dimension or address-space checks.
- Recorded 100,000-nonzero sparse and 200,000-dimensional matrix-free `-O3`
  qualification cases with nonzero/allocation/storage/product/iteration/
  residual/timing evidence.
- The complete platform, package, example, documentation, and archive matrix is
  recorded in `docs/releases/1.9.0/qualification.md`.

### Compatibility

- Existing public signatures, defaults, and `TMatrixKitSparse` behavior remain
  available. Legacy-to-typed sparse conversion is explicit.
- The 2.0 contract and migration example are preview evidence only. No 2.0
  removal, default change, or later-roadmap implementation is included.

## [1.8.0] - 2026-07-30

### Added

- Explicit local xoshiro256** random state and constant-memory mergeable
  online statistics, with replay, split-stream, and bounded-state tests.
- Arbitrary-length/single/batched/2-D FFTs, direct/FFT/overlap convolution,
  correlation, rational resampling, spectra, analytic signals, Haar transform,
  and bounded block/FIR/biquad processing.
- Paired distribution APIs, parameter estimates, common inference/effect/
  correction results, SVD OLS diagnostics, and separation-aware binary
  logistic regression.
- Typed-dense PCA, seeded k-means++, hierarchy, fitted standardization,
  deterministic splits, binary LDA, seeded classification/regression forests,
  an exact low-dimensional KD tree, and scalar/multivariate Kalman filtering.
- Invariant text, delimited text, a dense Matrix Market subset, and
  versioned checksummed little-endian numerical and random-state persistence.
- Versioned selected-model adapters, typed metadata/complex summaries, and a
  resource-bounded scalar/vector/matrix expression evaluator.
- Audited 1.7 gap closure: classical spline boundaries, explicit complex-step
  and vector AD, cubature/local-RNG Monte Carlo, scaled/covariance-aware
  fitting, complex polynomial roots, component ODE tolerances, detailed
  optimization/workspaces, two-phase simplex, and QP outcome certificates.
- Deterministic serial blocked and automatic typed dense multiplication using
  the portable kernels as cross-path correctness oracles.
- Cross-domain and interchange/replay examples, capability records, release
  notes, benchmark comparison, and qualification evidence.

### Fixed

- Made simultaneous complex polynomial-root initialization
  non-conjugate-symmetric, removing a platform-rounding-dependent Win32
  convergence failure.

### Validation

- Release-qualified on 2026-07-30 with 899 passing tests under Win64 normal,
  `-O3`, and checked-heap builds, plus 899 passing tests under Win32 `-O2`.
- Built and ran all 22 examples, built both Lazarus packages for Win64 and
  Win32, and passed documentation checks covering 50 pages, 22 examples, and
  248 public symbols.
- Rebuilt and verified the checksummed clean source archive, then reran its
  899-test suite, all 22 examples, and documentation checks.
- Passed the required Linux and Windows GitHub Actions pull-request and push
  workflows on the qualified release branch.

### Compatibility

- Existing 1.7 and earlier public signatures remain available. The 1.8 APIs
  are additive; the legacy `EngineeringLib.Signal` FFT remains unchanged.
- No parallel/SIMD ABI, advanced filter-design/broader-wavelet surface,
  survival/factor/robust-covariance family, implicit stiff ODE, or general
  model/decomposition persistence is claimed stable.

## [1.7.0] - 2026-07-30

### Added

- Reusable barycentric, rational, PCHIP, Akima, bilinear/bicubic, IDW, RBF,
  and thin-plate interpolation with explicit ownership and scale limitations.
- Scale-aware finite gradients/Jacobians/Hessians, forward dual-number
  automatic differentiation, and pre-solve derivative checking.
- Adaptive Gauss-Kronrod finite/improper integration, deterministic
  quasi-Monte-Carlo integration, typed-QR linear fitting, damped robust
  nonlinear least squares, vector Newton equations, and adaptive
  Dormand-Prince ODEs with dense output and event detection.
- A shared `TIterationStatus` diagnostic vocabulary and dense convex QP/SOCP
  workflows with objective, feasibility, optimality, iteration, and evaluation
  results.
- End-to-end modelling and convex-optimisation examples, selection guides,
  tests, capability records, release notes, and qualification evidence.

### Changed

- `PenaltyMethod` and `Maximize` no longer serialize through unit-global
  callback bridges; their callback paths are reentrant.
- The Lazarus package and distribution metadata now identify version 1.7.0 and
  include every new unit.

### Compatibility

- Existing 1.6 and earlier public signatures remain available. The 1.7 APIs
  are additive.

## [1.6.0] - 2026-07-27

### Added

- Added reusable single/double real/complex Householder QR and
  column-pivoted QR factors, full-rank and rank-revealing least-squares solves,
  copied compact factors/permutations, numerical-rank decisions, and
  inspectable residual/backward-error diagnostics.
- Added reusable compact one-sided Jacobi SVD factors for tall, square, and
  wide matrices plus vector/multiple-RHS rank-deficient and underdetermined
  minimum-norm solves.
- Added full ascending symmetric real and Hermitian complex eigensystems with
  normalized eigenvectors, deterministic cyclic-Jacobi convergence outcomes,
  and single/double scalar parity.
- Added lower/upper, unit/non-unit triangular solves for ordinary, transposed,
  and conjugate-transposed systems.
- Extended LU and Cholesky factors additively with `ConditionIndicator` and
  `SolveWithInfo`, and added diagnostic square and positive-definite
  convenience entry points without changing the 1.5 solve contract.
- Added the 1.6 design record, solver-selection and migration guides, realistic
  calibration/minimum-norm/eigen example, capability metadata, focused
  public/numerical tests, deterministic factor-reuse benchmarks, release
  notes, and qualification report.

### Compatibility

- Preserved every `IMatrix`, `TMatrixKit`, `IVector`, and typed 1.5 entry
  point. No API was removed or deprecated, and compatibility decompositions
  are not silently rerouted where their contracts differ.

## [1.5.0] - 2026-07-26

### Added

- Added 32-byte-aligned contiguous row-major single/double real/complex dense
  matrices with checked native-size shapes, retained-owner mutable views,
  explicit clones, and explicit compatibility conversions.
- Added matching allocating and `Into` dense kernels for elementwise
  arithmetic, AXPY, scalar-function application, reductions,
  transpose/conjugation, compensated products, and dot products.
- Added allocation-free operator-friendly 2x2 real/complex value matrices,
  batch types, and explicit flat/nested, precision, real/complex, and
  compatibility conversions.
- Added pivoted-LU `Solve(A, B)`, reusable LU factors, and real/complex
  Cholesky factors for vector and multiple right-hand sides.
- Added `TSingleComplex`, the typed dense migration/design guides, capability
  inventory, support matrix, solve example, benchmark, and completion-gate
  tests.

### Compatibility

- Preserved `IMatrix`, `TMatrixKit`, `IVector`, and all existing unit entry
  points. No API was removed or deprecated.

## [1.4.0] - 2026-07-25

### Added

- Added componentwise `+`, binary and unary `-`, scalar `*` in both operand
  orders, and vector/scalar `/` operators for `GeometryLib.Geometry`
  `TVector2D` and `TVector3D`. The fixed-size value records retain IEEE-754
  `Double` results for signed zero, NaN, infinity, overflow, and zero-scalar
  division without mutating either operand.
- Added focused GeometryLib operator, edge-case, algebraic-property, and
  public-API smoke coverage, plus a runnable Theodorus-spiral demonstration in
  the geometry example.

### Fixed

- Made `TVector2D` and `TVector3D` magnitude and normalization scale-safe for
  finite tiny and large components. Normalization now accepts every finite
  non-zero vector and rejects exact-zero or non-finite vectors explicitly.

## [1.3.0] - 2026-07-23

### Added

- Added the 1.3.0 complex and vector foundation with `MathBase.Complex`:
  the double-precision `TComplex` record, stable arithmetic and magnitude,
  principal elementary functions, and `TComplexArray`.
- Added `AlgebraLib.VectorKernels` and its `TVectorKit` facade for finite,
  contiguous real and complex array-vector arithmetic, including scale-safe
  norms and conjugating complex dot products. `AlgebraLib.Vectors` continues
  to preserve the existing matrix-as-vector aliases while re-exporting the new
  array-vector API.
- Added `TComplexArray` FFT/IFFT overloads that preserve the existing
  split-real/imaginary signal API, documentation, a runnable complex-vector
  example, and focused tests.
- Hardened complex division and principal branch behavior, added inverse
  complex trigonometric and hyperbolic functions, and made `TComplexArray` the
  native FFT representation.
- Expanded vector kernels with stable reductions, elementwise arithmetic, and
  allocation-avoiding `...Into` destination-buffer procedures.
- Added representative complex, vector, and FFT benchmarks plus public API
  smoke coverage.

### Fixed

- Preserved tiny `CAsinh`/`CAtanh` inputs and replaced target-sensitive
  `z*z` cancellation with scaled component formulas for large inverse complex
  functions.
- Defined infinity/NaN behavior for complex magnitude, exponential, and square
  root calculations, and retained signed-zero branch sides for inverse
  hyperbolic functions.
- Updated CI to compile and execute the standalone `.pas` examples after their
  rename from `.lpr`.

## [1.2.3] - 2026-07-21

### Changed

- Reworked `MathBase.Precision` around a higher-accuracy Lanczos log-gamma,
  cancellation-resistant beta evaluation, convergence-checked incomplete-beta
  fractions, and direct incomplete-gamma normal tails.
- Normal, lognormal, beta, Student-t, and F survival functions now evaluate
  upper tails directly instead of subtracting a rounded CDF; F-distribution
  arguments avoid overflowing `d1*x`. Normal-tail approximations in statistics
  use the same direct-tail path.
- Hyperbolic and inverse-hyperbolic helpers preserve tiny arguments and avoid
  unstable exponential/logarithmic cancellation. Two-dimensional vector
  magnitude now uses the scaled hypotenuse kernel.

### Fixed

- Corrected `MathBase.Precision.StudentT` to use the required `df/2`
  incomplete-beta shape parameter instead of `(df+1)/2`, fixing t-test
  p-values built on the shared helper.
- Invalid low-level special-function shape parameters now return NaN
  predictably, and iterative special functions no longer return an
  unconverged partial result.
- Rebased the K-S normality reference on the full-precision normal CDF instead
  of the previous low-accuracy error-function approximation, and made its
  empirical CDF fractions explicitly double precision across FPC targets.

### Tests

- Added special-function reference, symmetry, invalid-input, small-argument,
  large-vector, and representable extreme-tail regressions, bringing the suite
  to 798 tests. Cross-platform cases now pin complement inputs and empirical
  fractions to `Double` before comparing extreme-tail and K-S references.

## [1.2.2] - 2026-07-18

### Documentation

- Added newcomer-oriented MathBase and NumericsLib walkthroughs, giving every
  documented domain a runnable example, plus an indexed learning path for all
  14 examples.
- Reviewed all examples for concise purpose, input, interpretation, and method-
  selection guidance; corrected the statistics walkthrough to use a local,
  reproducible bootstrap seed and clarify p-value interpretation.
- Added 1.2.2 release notes and updated version and release references.

### Tooling

- Added shell and PowerShell entry points that compile every example into an
  ignored `example-bin/` directory, and made CI exercise both the scripts and
  the resulting programs on their native platforms.

## [1.2.1] - 2026-07-18

### Documentation

- Defined consistent terminology for the mathlib-fp project, domains, Pascal
  unit families, units, Kit classes, focused aliases, and the Lazarus package.
- Added a public API naming inventory and aligned guides, source headers, and
  contributor guidance with it without renaming existing public identifiers.

### Tests

- Added compile-time smoke coverage for every documented Kit class and focused
  alias, and registered the existing Engineering focused-alias tests in the
  main test runner, bringing the current suite to 789 tests.

## [1.2.0] - 2026-07-18

### Added

- `EngineeringLib.Common` with `EEngineeringError` and domain-specific
  exceptions for fluid dynamics, thermodynamics, signals, and unit conversion.
- Seeded `CreateRandom`, `BootstrapMean`, and
  `BootstrapConfidenceInterval` overloads that are reproducible without
  changing global random state.
- `PolynomialFeatures(..., IncludeBias)` overload so callers can omit the bias
  column when fitting models that already estimate an intercept.
- Edge, property, residual, deterministic-randomness, FinanceLib focused-unit,
  rounding, UTF-8, parallel-multiplication, and numerical reference coverage,
  bringing the suite to 788 tests.
- Representative performance benchmarks for statistics sorting, convex hulls,
  and dense matrix multiplication, with CI compilation coverage.
- Focused `EngineeringLib.Velocity` and `EngineeringLib.Pressure` entry units
  now expose directly nameable exception aliases and have direct compilation
  and runtime coverage.

### Changed

- Replaced hard-coded eigendecomposition and power-method cases with general
  real algorithms and residual-based convergence checks.
- Fractional matrix powers now use the symmetric eigendecomposition and require
  a symmetric positive-definite matrix; integer powers use exponentiation by
  squaring.
- Matrix multiplication uses an operation-count threshold, caps worker count,
  propagates worker failures, and falls back safely on Unix programs without a
  thread manager.
- ML entry points consistently reject empty, ragged, non-finite, mismatched,
  or out-of-range inputs with `EMLError`.
- Financial methods that expose `ADecimals` now apply it consistently. NPV
  rounds only its final result, and amortization schedules use the requested
  precision for payment amounts.
- Undefined financial ratios now raise `EFinanceError` when a required
  denominator is zero instead of returning a fabricated zero.
- `FinanceLib.Bonds` and `FinanceLib.NPV` remain lightweight focused entry
  units and now export directly nameable supporting aliases for their cash-flow
  and amortization types.
- Random-producing library functions no longer call `Randomize` internally.
- The test runner installs `cthreads` first on Unix and verbose algebra-test
  output is opt-in through `MATHLIB_TEST_VERBOSE`.
- The Lazarus package version is now 1.2.0 and includes the shared engineering
  exception unit.
- The Lazarus package and registration unit are now named `mathlib_fp` to match
  the mathlib-fp project name.
- Lazarus 4.8 is the minimum supported Lazarus version; CI validates the
  package against that baseline.
- `EngineeringLib.Signal.TDoubleArray` now aliases the shared
  `MathBase.SharedTypes.TDoubleArray` type.
- `TFluidDynamicsKit.PumpHead` now accepts explicit inlet and outlet velocities
  and implements the Bernoulli velocity-head term `(v2²-v1²)/(2g)`.
- General-purpose statistics and geometry sorts now use O(n log n) algorithms
  instead of quadratic insertion sorts.
- Root finders expose detailed convergence records, iterative matrix and scalar
  solvers report exhaustion explicitly, PCA records per-component iterations,
  and linear programming exposes a precise termination status.
- Linear regression now uses centered Householder QR instead of normal
  equations, improving behavior for high-offset and ill-scaled data.

### Fixed

- Fixed example 11's unsupported format specifier and duplicate polynomial
  intercept, which previously caused a singular regression system.
- Unknown unit names no longer silently default to length. Non-`Try` APIs raise
  `EUnitConversionError`; `Try...` APIs retain their `False` contract.
- Significant-digit formatting now uses stable round-half-to-even behavior on
  both Win32 extended-precision and Win64 targets.
- Fixed `InternalRateOfReturn`, which previously returned its initial 10% guess
  without iterating. It now brackets and bisects positive or negative rates and
  reports invalid or unbracketable cash-flow inputs with `EFinanceError`.
- Corrected FinanceLib signatures, result-type scope, numeric examples, and
  exception contracts in the API guide and source comments.
- Corrected odd-order high-pass and band-stop FIR centre indexing, added safe
  FFT/IFFT empty and mismatched-array handling, and documented the complete
  N-bin spectral outputs.
- Humidity-ratio and adiabatic calculations now reject invalid pressure and
  specific-heat-ratio domains with `EThermodynamicsError`.
- Engineering comments and API documentation now cover focused aliases,
  formula domains, signal shapes, every UnitConversion public API, exact unit
  names, fixed-duration time conventions, and locale-sensitive parsing.
- Removed all compiler warnings from clean normal and UTF-8 builds.
- Fixed broken source links, stale API names, version text, and random/bootstrap
  contracts across the documentation.
- Corrected matrix inverse permutation handling, LU row swaps, scale-relative
  rank/singularity decisions, exact triangular cleanup, and large-norm matrix
  exponentials, including architecture-independent overflow reporting.
- Corrected forward ray-circle semantics, polygon-boundary classification,
  non-negative radius validation, and zero-vector angle handling.
- Corrected exact small-sample Mann-Whitney p-values, K-S D/p-value semantics,
  Shapiro-Wilk normal scores, and pooled-variance Cohen's d.
- Corrected FFT period-bin mapping and ARIMA MA/integration forecasts.
- Added checked combinatorics overflow paths and overflow-safe modular
  exponentiation, a Win32-safe sieve index path, plus stable hyperbolic and
  hypotenuse calculations.
- Strengthened finite-value, dimension, domain, and callback validation across
  numerical, optimization, time-series, matrix, geometry, and ML entry points.

---

## [1.1.0] - 2026-04-16

### Added

#### NumericsLib — new library (`src/NumericsLib.Numerics.pas`, class `TNumericsKit`)

A complete numerical methods library with no external dependencies.

##### Root Finding

- `Bisection` — guaranteed bracketed convergence; raises `EInvalidArgument` when f(a)·f(b) ≥ 0
- `NewtonRaphson` — fast quadratic convergence using the function and its derivative
- `Brent` — hybrid method combining bisection, secant, and inverse-quadratic interpolation; the recommended general-purpose solver
- `Secant` — derivative-free quasi-Newton method requiring two initial guesses

##### Numerical Integration (Quadrature)

- `TrapezoidalRule` — composite trapezoidal rule; O(h²) accuracy
- `SimpsonRule` — composite Simpson's rule; O(h⁴) accuracy; auto-increments odd N to even
- `GaussLegendre5` — 5-point Gauss-Legendre quadrature; exact for polynomials up to degree 9

##### ODE Solvers (dy/dt = f(t, y))

- `EulerStep` / `EulerSolve` — 1st-order explicit Euler method
- `RK4Step` / `RK4Solve` — classic 4th-order Runge-Kutta; local error O(h⁵)
- Both solvers return a `TODESolution` record with aligned `T` and `Y` arrays

##### Interpolation

- `LinearInterp` — piecewise linear with binary-search interval lookup; clamps at endpoints
- `LagrangeInterp` — global Lagrange polynomial through all knots
- `CubicSplineBuild` / `CubicSplineEval` — natural cubic spline solved via the Thomas tridiagonal algorithm; exact at every knot

##### NumericsLib test coverage

39 new tests in `tests/TestNumericsLib.pas` verify analytically known results: `√2`, the Dottie number, `∫x³ dx = 0.25`, exponential ODE exact solution, harmonic oscillator, and spline exactness at knots.

#### EngineeringLib.Signal — FFT and FIR filter design (replacing stubs)

##### FFT (Cooley-Tukey radix-2 DIT)

- `FFT(var RealPart, ImagPart; Inverse)` — in-place FFT/IFFT; length must be a power of 2
- `CalculateFFT` — real input → complex spectrum; auto-pads to next power of 2
- `CalculateIFFT` — complex spectrum → real signal
- `CalculateFFTMagnitudePhase` — complete N-bin magnitude and phase spectra

##### FIR Filter Design (windowed-sinc)

- `DesignFIRLowPass(CutoffFreq, Order, WindowType)` — normalised cutoff in (0, 0.5)
- `DesignFIRHighPass(CutoffFreq, Order, WindowType)` — spectral inversion of low-pass
- `DesignFIRBandPass(LowCutoff, HighCutoff, Order, WindowType)` — difference of two low-pass filters
- `DesignFIRBandStop(LowCutoff, HighCutoff, Order, WindowType)` — notch/band-reject filter
- `ApplyFIRFilter(Signal, Coeffs)` — direct-form convolution; output length = N + M − 1

All FIR designs produce symmetric (linear-phase) coefficients. Low-pass is
normalised to unit DC gain; high-pass and band-stop use spectral inversion.

##### Signal test coverage

`tests/TestEngineeringLib_Signal.pas` expanded from 11 to 52 tests covering FFT linearity, Parseval's theorem, round-trip IFFT accuracy, DC/Nyquist correctness, FIR coefficient symmetry, and `ApplyFIRFilter` impulse response.

### Changed

- `EngineeringLib.Signal` — `CalculateFFT` and `CalculateFFTMagnitudePhase` were stubs that raised `Exception` unconditionally; both are now fully implemented.
- `tests/TestRunner.lpr` — `TestNumericsLib` registered alongside the existing test suites.

---

## [1.0.1] - 2026-04-16

### Fixed

- `AlgebraLib.Matrices` — `TMatrixKit.IsPositiveDefinite` previously used an insufficient check (determinant > 0 and positive diagonal elements). It now attempts a Cholesky factorisation; success is the definitive test for symmetric positive definite matrices.
- `AlgebraLib.Matrices` — `TMatrixKit.IsPositiveSemidefinite` had the same flaw. It now computes all eigenvalues via `EigenDecomposition` and checks that none are less than −1e-9.
- `AlgebraLib.Matrices` — `TMatrixKit.Cholesky` previously called `IsPositiveDefinite` as a pre-check, creating a circular dependency after the above fix. The guard is now an inline check: if the diagonal term under the square root is negative, `EMatrixError` is raised immediately.

### Performance

- `AlgebraLib.Matrices` — `TMatrixKit.Determinant` replaced recursive cofactor expansion (O(n!)) with LU-based calculation (O(n³)).
- `AlgebraLib.Matrices` — `BLOCK_SIZE` increased from 4 to 64 for better L1 cache utilisation.
- `AlgebraLib.Matrices` — `TMatrixKit.Multiply` now spawns parallel worker threads for matrices with 64 or more rows.

---

## [1.0.0] - 2026-04-14

### Changed

- The math modules (`TStatsKit`, `TFinanceKit`, `TMatrixKit`, `TTrigKit`, and supporting units) have been separated from [tidykit-fp](https://github.com/ikelaiah/tidykit-fp) into this standalone monorepo.
- Source reorganised into focused sub-libraries: `MathBase`, `AlgebraLib`, `FinanceLib`, `EngineeringLib`, and `StatsLib`, each with its own `README.md`.
- Unit namespaces updated to match the new library structure (e.g. `MathBase.SharedTypes`, `AlgebraLib.Matrices`, `StatsLib.Stats`).
- `EngineeringLib` expanded with `EngineeringLib.FluidDynamics`, `EngineeringLib.Thermodynamics`, `EngineeringLib.Signal`, and `EngineeringLib.UnitConversion`.
- `MathBase` expanded with `MathBase.Trigonometry`.

### Removed

- All non-math modules (Strings, FS, DateTime, JSON, Logger, Request, Crypto, Archive) are no longer part of this repository; they remain in tidykit-fp.

---

## [0.1.5] - 2025-04-21 (tidykit-fp era)

### Added

- Ubuntu 24.04.02 compatibility for DateTime and FS modules.
- Automatic test environment detection for the HTTP request module.
- HTTP fallback mechanism for testing HTTPS endpoints when OpenSSL is unavailable.
- Cross-platform SSL/TLS initialisation support for HTTP requests.

### Fixed

- File timestamp handling issues on Unix systems.
- Path normalisation for cross-platform compatibility.
- OpenSSL initialisation and error handling on Linux systems.

---

## [0.1.0] - 2025-03-13 (tidykit-fp era — initial release)

### Added

- `TStatsKit` — statistical calculations.
- `TFinanceKit` — financial mathematics.
- `TMatrixKit` — matrix operations with decompositions.
- `TTrigKit` — trigonometric functions.
- JSON operations, logging, cryptography (SHA3, SHA2, AES-256), archive, HTTP client.
