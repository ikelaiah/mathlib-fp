# mathlib-fp examples

These runnable programs now cover every documented mathlib-fp domain. They are
walkthroughs of representative workflows, not an exhaustive listing of every
public method; the linked domain guides are the complete API reference.

New to the library? Start with
[`00_getting_started.pas`](00_getting_started.pas), then choose the workflow
closest to your project. For a shorter task-first route, use the
[beginner guide](../docs/start/beginner-guide.md) and
[recipe index](../docs/start/recipes.md).

| Example | Domain | What it introduces |
| --- | --- | --- |
| `00_getting_started.pas` | MathBase | Setup, shared arrays, constants, precision, and trigonometry |
| `01_stats_basics.pas` | StatsLib | Descriptive statistics, correlation, and bootstrap intervals |
| `02_hypothesis_test.pas` | StatsLib | Hypothesis tests and interpretation |
| `03_matrix_operations.pas` | AlgebraLib | Matrices, arithmetic, and decompositions |
| `04_finance_npv_irr.pas` | FinanceLib | Cash flows, NPV, and IRR |
| `05_unit_conversion.pas` | EngineeringLib | Type-safe physical unit conversions |
| `06_fluid_dynamics.pas` | EngineeringLib | Pipe flow, Bernoulli, head loss, and aerodynamics |
| `07_probability.pas` | ProbabilityLib | Distributions and log p-values from contingency tables |
| `08_combinatorics.pas` | CombinatoricsLib | Counting, sequences, permutations, and number theory |
| `09_optimization.pas` | OptimizationLib | Scalar, multivariate, constrained, and linear optimisation |
| `10_timeseries.pas` | TimeSeriesLib | Smoothing, decomposition, forecasting, and anomalies |
| `11_machinelearning.pas` | MLLib | Preprocessing, models, clustering, PCA, and metrics |
| `12_geometry.pas` | GeometryLib | Vector arithmetic and normalization, 2-D/3-D geometry, intersections, hulls, and transforms |
| `13_numerical_methods.pas` | NumericsLib | Roots, integration, ODEs, interpolation, and errors |
| `14_complex_vectors.pas` | MathBase / AlgebraLib / EngineeringLib | Complex inverse functions, elementwise and reusable-buffer vector kernels, Hermitian dot products, and complex FFT round trips |
| `15_typed_dense_solve.pas` | AlgebraLib | Infer item prices from receipt totals with a typed direct solve, then price a new order |
| `16_dense_solver_selection.pas` | AlgebraLib | Choose QR, SVD minimum norm, and a symmetric eigensystem for realistic calibration tasks |
| `17_numerical_modelling.pas` | NumericsLib | Monotone interpolation, noisy/weighted/rank-deficient and badly-scaled bounded fitting, adaptive vector ODEs, and event diagnostics |
| `18_convex_optimization.pas` | OptimizationLib | Dense convex QP and second-order-cone models with feasibility and termination diagnostics |
| `19_applied_data_pipeline.pas` | DSP / StatsLib / NumericsLib / MLLib / TimeSeriesLib | Reuse shared containers across spectral analysis, streaming statistics, fitting, PCA, seeded clustering, and scalar Kalman filtering |
| `20_interchange_replay.pas` | MathBase / AlgebraLib | Round-trip a typed dense matrix and replay an explicitly saved local random-generator state |
| `21_release_1_8_workflows.pas` | DSP / StatsLib / MLLib / TimeSeriesLib / InterchangeLib | Block convolution, paired distribution APIs, leakage-safe preprocessing, seeded forests, multivariate Kalman filtering, model persistence, and bounded expressions |
| `22_sparse_end_to_end.pas` | AlgebraLib / MathBase | Assemble canonical sparse storage, round-trip Matrix Market, build IC(0), solve without densification, and interpret residual diagnostics |
| `23_api_migration_preview.pas` | Cross-domain migration | Run and verify typed dense and sparse solves, fitting, interpolation, optimisation, DSP, and statistics while preserving explicit compatibility paths |
| `24_sensor_pipeline.pas` | MathBase / EngineeringLib / StatsLib / TimeSeriesLib | Load and validate a bundled sensor CSV, FIR/Welch DSP, streaming statistics, trend and anomaly analysis, a non-finite diagnostic, and deterministic export |
| `25_numerical_modelling_optimisation.pas` | MathBase / NumericsLib / OptimizationLib | Fit and interpolate local data, solve a scalar root, run unconstrained and bounded optimisation, exercise convergence-failure and invalid-input diagnostics, and export |
| `26_probability_finance.pas` | MathBase / ProbabilityLib / StatsLib / FinanceLib | Seeded return simulation, distribution estimation, CAPM-style regression, NPV/IRR appraisal, an invalid-probability diagnostic, and a deterministic export |
| `27_bessel_functions.pas` | MathBase | Real order-zero/one Bessel J/Y values and a Wronskian check on the bounded 2.1 development surface |
| `28_modified_bessel_functions.pas` | MathBase | Real order-zero/one modified Bessel I/K values and a Wronskian check on the bounded 2.1 development surface |
| `29_elliptic_integrals.pas` | MathBase | Complete and incomplete Legendre elliptic integrals with parameter and endpoint conventions |
| `30_exponential_integrals.pas` | MathBase | Real Ei/E1 values, their negative-argument identity, and explicit pole/domain conventions |
| `31_gauss_hypergeometric.pas` | MathBase | Real bounded Gauss 2F1 series, a terminating polynomial, and the supported argument interval |
| `32_jacobi_elliptic_functions.pas` | MathBase | Real Jacobi sn/cn/dn with parameter and endpoint conventions, plus the defining identities |
| `33_elliptic_third_kind.pas` | MathBase | Bounded real complete and incomplete Legendre third-kind integrals |
| `34_hessenberg_reduction.pas` | AlgebraLib | Reduce a real dense matrix to upper Hessenberg form |
| `35_complex_hessenberg_reduction.pas` | AlgebraLib | Reduce a complex dense matrix with a unitary Hessenberg similarity |
| `36_real_schur_factorization.pas` | AlgebraLib | Compute a real Schur factorization with orthogonal Schur vectors |
| `37_real_nonsymmetric_eigen.pas` | AlgebraLib | Compute and order real nonsymmetric eigenpairs with residual diagnostics |
| `38_generalized_eigenproblem.pas` | AlgebraLib | Solve real and complex matrix pencils, including eigenvalues at infinity |
| `39_complex_schur_factorization.pas` | AlgebraLib | Compute a complex Schur factorization with unitary Schur vectors |
| `40_stiff_ode_sdirk.pas` | NumericsLib | Integrate a stiff forced ODE with SDIRK, analytic Jacobian, dense output, and a directional event |
| `41_sparse_direct_ordering.pas` | AlgebraLib | Analyze a sparse pattern, factor with minimum-degree ordering, and solve in the original coordinate order |
| `42_spectral_plan_reconstruction.pas` | EngineeringLib DSP | Reuse full-spectrum STFT analysis, edit a conjugate-bin pair, and reconstruct the complete original signal |
| `43_sos_iir_filter.pas` | EngineeringLib DSP | Design a stable Butterworth SOS low-pass, inspect its response, and preserve state across streaming blocks |
| `44_generalized_linear_models.pas` | StatsLib GLM | Fit logistic and Poisson models, inspect diagnostics, predict counts, and handle separation |
| `45_partial_least_squares.pas` | MLLib | Select PLS regression components by cross-validation for correlated predictors, then predict a new response |
| `46_bounded_global_search.pas` | OptimizationLib | Reproducible bounded differential evolution, separate local polishing, budgets and truthful termination |
| `47_grouped_model_validation.pas` | MLLib | Keep one group untouched while comparing PLS and OLS on the same rows |
| `48_chronological_validation.pas` | MLLib | Expanding chronological PLS windows with a gap and an untouched future holdout |
| `49_count_rates.pas` | StatsLib | Fit unequal Poisson exposure and predict new expected counts and rates |
| `50_frequency_weighted_glm.pas` | StatsLib | Store repeated observations once and verify weighted GLM predictions against explicit replication |
| `51_prediction_persistence.pas` | InterchangeLib | Project, save and reload GLM/PLS predictions and produce artifacts for a separate consumer |
| `52_parallel_multiply.pas` | AlgebraLib | Multiply a large dense product with caller-chosen workers and confirm bitwise agreement with the serial kernel |
| `53_circular_membrane.pas` | MathBase and NumericsLib | Find the first positive J2 zero and verify the fixed-rim condition for a circular membrane |
| `54_exact_sampling.pas` | MathBase and CombinatoricsLib | Count combinations beyond Int64 and compute a reduced exact sampling probability |
| `55_wavelet_dct_compression.pas` | EngineeringLib | Compare reconstruction errors after keeping 64 of 1,024 Haar, Daubechies or DCT coefficients |
| [`56_truncated_pca.pas`](56_truncated_pca.pas) | MLLib | Fit two components on 12 temperature sensors and compare held-out reconstruction with a training-mean baseline |
| [`57_sensor_dropout.pas`](57_sensor_dropout.pas) | TimeSeriesLib | Track position through partial sensor failures, two prediction-only steps and recovery with correlated readings |
| [`58_historical_trajectory.pas`](58_historical_trajectory.pas) | TimeSeriesLib | Compare a cart's forecast, online estimate and reconstructed path after two missing readings |
| [`59_polyphase_resampling.pas`](59_polyphase_resampling.pas) | EngineeringLib | Convert 48 kHz to 32 kHz in uneven blocks and check delay, tail length and alias rejection against batch output |
| [`60_streaming_dsp_checkpoints.pas`](60_streaming_dsp_checkpoints.pas) | EngineeringLib, InterchangeLib | Pause a filtered 48 kHz recording, [resume at 32 kHz](../docs/guides/domains/interchange.md#streaming-dsp-checkpoints) and compare every output bit. |
| [`61_fir_response.pas`](61_fir_response.pas) | EngineeringLib | [Design a low-pass FIR in hertz](../docs/guides/domains/engineering.md#fir-design-and-response-in-hertz), measure two tones and check the streaming tail (2.25.0) |
| [`62_array_calibration.pas`](62_array_calibration.pas) | AlgebraLib | [Broadcast per-channel calibration](../docs/guides/domains/algebra.md#calibrate-multidimensional-arrays) and select a trial (2.26.0) |
| [`63_center_trials.pas`](63_center_trials.pas) | AlgebraLib | [Center each trial](../docs/guides/domains/algebra.md#reduce-one-array-axis) and report channel spread and peak sample index (2.27.0) |
| [`64_reorder_trials.pas`](64_reorder_trials.pas) | AlgebraLib | [Reorder array axes](../docs/guides/domains/algebra.md#reorder-array-axes) for a trial matrix (2.28.0) |
| [`65_channel_statistics.pas`](65_channel_statistics.pas) | AlgebraLib | [Reduce multiple axes](../docs/guides/domains/algebra.md#reduce-multiple-axes) to estimate channel means and spread across trials (2.29.0) |
| [`66_vector_transforms.pas`](66_vector_transforms.pas) | AlgebraLib | [Calibrate power readings](../docs/guides/domains/algebra.md#transform-real-vectors) and keep the previous log report on invalid input |
| [`67_strided_channels.pas`](67_strided_channels.pas) | AlgebraLib | [Read the middle sensor](../docs/guides/domains/algebra.md#read-interleaved-channels) and scale its readings into a reusable buffer |
| [`68_reuse_workers.pas`](68_reuse_workers.pas) | AlgebraLib | [Reuse workers for Double products](../docs/guides/domains/portable-performance.md#reuse-workers-for-double-products) across eight batches |
| [`69_repeated_solves.pas`](69_repeated_solves.pas) | AlgebraLib | [Reuse a Cholesky factor](../docs/guides/domains/dense-linear-algebra.md#solve-repeated-systems) across changing loads |

## Build and run

From the `examples` directory:

```bash
mkdir -p lib
fpc -Fu../src -FUlib 00_getting_started.pas
./00_getting_started
```

On Windows, run `00_getting_started.exe`. In Lazarus, add `../src` under
**Project Options -> Compiler Options -> Paths -> Other Unit Files**, or install
the package at
[`packages/lazarus/mathlib_fp.lpk`](../packages/lazarus/mathlib_fp.lpk).

Generated unit files go into `lib/` because of `-FUlib`. Keeping compiler output
there makes the example directory easy to browse and clean.

### Compile every example

From the repository root, use the script for your shell. Both scripts compile
all `.pas` files into `example-bin/` and keep generated units in
`example-bin/units/`:

```bash
sh ./build-examples.sh
```

```powershell
.\build-examples.ps1
```

Set the `FPC` environment variable for the shell script, or pass
`-Compiler <path>` to the PowerShell script, when `fpc` is not on `PATH`.
The release-facing dense, sparse, and migration examples also have checked
output/status contracts in `output-contracts.json`; from the repository root,
run `python tools/check_example_output.py` after compiling the examples.

## Suggested learning path

1. Run `00_getting_started.pas` to verify installation and learn the common
   types used across domains.
2. Read and modify one domain example. Changing its literal input values is a
   quick way to learn the API.
3. Open the corresponding guide in [`../docs`](../docs/index.md) for complete
   signatures, validation rules, and exception contracts.
